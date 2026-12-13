import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'common/how_to_play.dart';
import 'game/level_tile_look.dart';
import 'hexablock_app.dart';
import 'leaderboard/game_miniature.dart';
import 'platform/audio_manager.dart';
import 'platform/connectivity_plus_monitor.dart';
import 'platform/flutter_asset_reader.dart';
import 'platform/flutter_secure_store.dart';
import 'platform/game_audio.dart';
import 'platform/game_sounds.dart';
import 'platform/shared_preferences_store.dart';
import 'platform/silent_audio_output.dart';
import 'platform/sound_player.dart';
import 'platform/system_clock.dart';
import 'rendering/board_palette.dart';
import 'rendering/hex_board_renderer.dart';
import 'rendering/onix/tile_look.dart';

/// The wired Layer 2/3 graph assembled by [CompositionRoot] (ADR-0003,
/// ADR-0009, ADR-0012).
typedef ApplicationGraph = ({
  AppDatabase database,
  VariantRegistry variants,
  IProgressRepository progress,
  ISavedGameRepository savedGames,
  ILevelRepository levels,
  ISessionStore sessions,
  CurrentPlayer player,
  SessionManager sessionManager,
  IListGamesUseCase listGames,
  IListLevelsUseCase listLevels,
  IStartGameUseCase startGame,
  IContinueGameUseCase continueGame,
  IRetryGameUseCase retryGame,
  IPlayNextLevelUseCase playNextLevel,
  ILeaveGameUseCase leaveGame,
  IApplyMoveUseCase applyMove,
  ICanApplyMoveUseCase canApplyMove,
  IUndoMoveUseCase undoMove,
  IRedoMoveUseCase redoMove,
  IPauseGameUseCase pauseGame,
  IResumeGameUseCase resumeGame,
  ISyncWithServerUseCase syncWithServer,
  IRegisterUseCase register,
  ISignInUseCase signIn,
  ISignOutUseCase signOut,
  IGetAccountUseCase getAccount,
  IGetLeaderboardUseCase getLeaderboard,
  IConnectivity connectivity,
});

/// The only place that creates and wires the objects of the app.
///
/// Dependencies are wired by hand, with no dependency injection or state
/// management library (ADR-0003, ADR-0007, ADR-0012). Tests pass in-memory
/// ports.
class CompositionRoot {
  /// Creates the root over the database, which each platform opens its own way;
  /// optional ports replace the device's defaults for tests.
  CompositionRoot({
    required this._database,
    this._store,
    this._secureStorage,
    IAssetReader? assets,
    IGameAudio? audio,
    IClock? clock,
    IRandomSource? random,
    IHttpClient? httpClient,
    IConnectivity? connectivity,
    Uri? apiBaseUrl,
    this._deviceLanguage,
    this.showsSplash = false,
  }) : _assets = assets ?? const FlutterAssetReader(),
       _audio = audio ?? const SilentAudioOutput(),
       _clock = clock ?? const SystemClock(),
       _random = random ?? Mulberry32(0),
       _httpClient = httpClient ?? PackageHttpClient(),
       _connectivity = connectivity ?? ConnectivityPlusMonitor(),
       _apiBaseUrl =
           apiBaseUrl ??
           Uri.parse(
             const String.fromEnvironment(
               'API_BASE_URL',
               defaultValue: defaultApiBaseUrl,
             ),
           );

  /// Where preferences are kept; null means the device's `shared_preferences`.
  final IKeyValueStore? _store;

  /// Where auth sessions are kept; null means `flutter_secure_storage`.
  final ISecureStorage? _secureStorage;

  /// Local SQLite database.
  final AppDatabase _database;

  /// Whether the app opens on its loading screen; a device does.
  final bool showsSplash;

  /// The phone's language code; null means the device's.
  final String? _deviceLanguage;

  final IAssetReader _assets;
  final IGameAudio _audio;
  final IClock _clock;
  final IRandomSource _random;
  final IHttpClient _httpClient;
  final IConnectivity _connectivity;
  final Uri _apiBaseUrl;

  /// The sounds of many pitches each game plays, loaded when it opens (spec
  /// §10.2). Which sound each moment has is in [GameSounds].
  static const Map<String, List<String>> soundRuns = {
    'hexa-lines': ['pop_s0', 'pop_s2', 'pop_s4', 'pop_s6'],
    'hexa-fit': ['pop_s0'],
    'hexa-sort': ['land', 'pop_s0'],
    'hexa-merge': ['merge'],
  };

  /// The audio of the device.
  static AudioManager deviceAudio() {
    unawaited(
      AudioPlayer.global
          .setAudioContext(onixAudioContext())
          .catchError((Object error) => debugPrint('audio: $error')),
    );
    return AudioManager(
      AudioplayersEffectsPlayer(),
      AudioplayersMusicPlayer(AudioPlayer()),
      'audio/music_loop.wav',
    );
  }

  static const int _linesBoardRadius = 4;
  static const int _mergeBoardRadius = 2;

  /// How each game is played (FR-17, mockups 19 to 19d); only Hexa Fit has
  /// a clock to stop and a stars rule to tell.
  /// The thumbnail of each home card (spec §6.2): a small board with a few
  /// tiles, drawn by the game's renderer. They are decoration, not levels,
  /// and not the prototype's demo boards (§6.7).
  static final Map<String, BoardView> _previews = {
    'hexa-lines': _preview(2, {
      (-2, 1): ['violet'],
      (-1, 1): ['violet'],
      (0, 1): ['violet'],
      (1, 1): ['violet'],
      (-1, -1): ['orange'],
      (0, -1): ['orange'],
      (0, -2): ['cyan'],
      (1, -2): ['cyan'],
      (2, -1): ['red'],
      (1, 0): ['green'],
      (-2, 2): ['yellow'],
      (0, 2): ['red'],
    }),
    'hexa-fit': _preview(2, {
      (0, -2): ['piece-0'],
      (1, -2): ['piece-0'],
      (-1, -1): ['piece-0'],
      (2, -2): ['piece-1'],
      (2, -1): ['piece-1'],
      (1, -1): ['piece-1'],
      (-2, 1): ['piece-2'],
      (-1, 1): ['piece-2'],
      (-2, 2): ['piece-2'],
    }),
    'hexa-sort': _preview(
      1,
      {
        (0, -1): ['cyan', 'cyan', 'cyan', 'red', 'red'],
        (1, -1): ['yellow', 'yellow', 'yellow', 'yellow'],
        (-1, 0): ['green', 'violet', 'violet'],
        (1, 0): ['orange', 'orange', 'orange', 'orange', 'orange', 'orange'],
        (0, 1): ['red', 'cyan', 'cyan'],
      },
      label: (tiles) =>
          '${tiles.reversed.takeWhile((t) => t == tiles.last).length}',
    ),
    'hexa-merge': _preview(1, {
      (0, -1): ['merge-4'],
      (1, -1): ['merge-2'],
      (-1, 0): ['merge-64'],
      (0, 0): ['merge-256'],
      (1, 0): ['merge-16'],
      (-1, 1): ['merge-8'],
      (0, 1): ['merge-2048'],
    }, label: (tiles) => tiles.single.substring('merge-'.length)),
  };

  /// The sample board of the entry of each game without levels (§6.7).
  static final Map<String, BoardView> _entryBoards = {
    'hexa-lines': _preview(3, {
      (-1, -2): ['red'],
      (0, -2): ['red'],
      (1, -3): ['cyan'],
      (2, -3): ['cyan'],
      (2, -2): ['cyan'],
      (-3, 1): ['violet'],
      (-2, 1): ['violet'],
      (-1, 1): ['orange'],
      (0, 0): ['yellow'],
      (1, 0): ['yellow'],
      (0, 1): ['yellow'],
      (3, -2): ['orange'],
      (2, 0): ['green'],
      (1, 1): ['green'],
      (-3, 3): ['cyan'],
      (-2, 3): ['cyan'],
      (-1, 2): ['violet'],
      (0, 3): ['red'],
      (-3, 0): ['orange'],
      (3, 0): ['green'],
    }),
    'hexa-merge': _preview(2, {
      (0, -2): ['merge-2'],
      (1, -2): ['merge-16'],
      (2, -2): ['merge-64'],
      (-1, -1): ['merge-8'],
      (0, -1): ['merge-32'],
      (1, -1): ['merge-128'],
      (-2, 0): ['merge-4'],
      (-1, 0): ['merge-256'],
      (0, 0): ['merge-2048'],
      (1, 0): ['merge-512'],
      (-2, 1): ['merge-2'],
      (-1, 1): ['merge-1024'],
      (0, 1): ['merge-8'],
      (-1, 2): ['merge-4'],
    }, label: (tiles) => tiles.single.substring('merge-'.length)),
  };

  static BoardView _preview(
    int radius,
    Map<(int, int), List<String>> tiles, {
    String Function(List<String> tiles)? label,
  }) => BoardView([
    for (var r = -radius; r <= radius; r++)
      for (var q = -radius; q <= radius; q++)
        if ((q + r).abs() <= radius)
          CellView(
            [q, r],
            tiles[(q, r)] ?? const [],
            tiles[(q, r)] == null || label == null ? '' : label(tiles[(q, r)]!),
            const [],
          ),
  ]);

  static const Map<String, HowToPlay> _howTo = {
    'hexa-lines': (
      gameId: 'hexa-lines',
      nameKey: 'gameLines',
      sections: [
        (
          headingKey: 'howToGoal',
          textKey: 'howToLinesStep1',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToControls',
          textKey: 'howToLinesStep2',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToEnd',
          textKey: 'howToLinesStep3',
          levelTextKey: '',
          levelFigures: {},
        ),
      ],
      stopsClock: false,
    ),
    'hexa-fit': (
      gameId: 'hexa-fit',
      nameKey: 'gameFit',
      sections: [
        (
          headingKey: 'howToGoal',
          textKey: 'howToFitStep1',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToControls',
          textKey: 'howToFitStep2',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToStarsHeading',
          textKey: 'howToFitStars',
          levelTextKey: 'howToFitStarsOfLevel',
          levelFigures: {'moves': 'hudMoves', 'time': 'hudTime'},
        ),
      ],
      stopsClock: true,
    ),
    'hexa-sort': (
      gameId: 'hexa-sort',
      nameKey: 'gameSort',
      sections: [
        (
          headingKey: 'howToGoal',
          textKey: 'howToSortStep1',
          levelTextKey: 'howToSortGoalOfLevel',
          levelFigures: {'goal': 'hudBlocks'},
        ),
        (
          headingKey: 'howToControls',
          textKey: 'howToSortStep2',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToEnd',
          textKey: 'howToSortStep3',
          levelTextKey: '',
          levelFigures: {},
        ),
      ],
      stopsClock: false,
    ),
    'hexa-merge': (
      gameId: 'hexa-merge',
      nameKey: 'gameMerge',
      sections: [
        (
          headingKey: 'howToGoal',
          textKey: 'howToMergeStep1',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToControls',
          textKey: 'howToMergeStep2',
          levelTextKey: '',
          levelFigures: {},
        ),
        (
          headingKey: 'howToEnd',
          textKey: 'howToMergeStep3',
          levelTextKey: '',
          levelFigures: {},
        ),
      ],
      stopsClock: false,
    ),
  };

  // The cell shape of every board: the rules and the screen share it (C-31).
  final ITopology _topology = HexTopology();

  // Told when a sync ends; the screens subscribe to it.
  final SyncAnnouncer _syncs = SyncAnnouncer();

  /// Assembles Layer 3 repositories, all four variant modules and Layer 2
  /// gameplay use cases (ADR-0012); it reads the Lines catalog asset first
  /// (LINES-5).
  Future<ApplicationGraph> buildGraph() async {
    final hexTopology = _topology;
    final topologies = TopologyRegistry()..register(hexTopology);
    const levelMapper = LevelMapper();
    final linesCatalog = await AssetLinesCatalog(_assets, hexTopology).load();

    final registry = VariantRegistry()
      ..register(
        HexaLinesModule(
          linesCatalog,
          _random,
          hexTopology,
          _linesBoardRadius,
          const LinesScoringPolicy(),
          LineClearRule<TileColor>(),
          LinesPresenter(hexTopology),
          LinesStateMapper(hexTopology, _random, linesCatalog),
        ),
      )
      ..register(
        HexaFitModule(
          FitLevelMapper(topologies, levelMapper),
          _clock,
          FitPresenter(hexTopology),
        ),
      )
      ..register(
        HexaSortModule(
          SortLevelMapper(topologies, levelMapper),
          _random,
          const SortScoringPolicy(),
          const CascadeTransferRule(),
          const SortPresenter(),
        ),
      )
      ..register(
        HexaMergeModule(
          _random,
          hexTopology,
          _mergeBoardRadius,
          const MergeScoringPolicy(),
          SlideMergeRule<NumberTile>(),
          const MergePresenter(),
          MergeStateMapper(hexTopology, _random),
        ),
      );

    final levels = DriftLevelRepository(_assets, _database, levelMapper);
    final savedGames = DriftSavedGameRepository(_database);
    final progress = DriftProgressRepository(
      _database,
      const ProgressRowMapper(),
      variants: registry,
    );
    final sessions = SecureSessionStore(_secureStorage ?? FlutterSecureStore());
    final player = CurrentPlayer(sessions, _clock);
    final sessionManager = SessionManager(const []);

    final results = BestResults(progress);
    final startGame = StartGameUseCase(
      registry,
      levels,
      progress,
      results,
      savedGames,
      _clock,
      player,
      sessionManager,
    );

    final accountGateway = HttpAccountGateway(_httpClient, _apiBaseUrl, _clock);
    final progressGateway = HttpProgressGateway(_httpClient, _apiBaseUrl);
    final leaderboardGateway = HttpLeaderboardGateway(_httpClient, _apiBaseUrl);
    final levelGateway = HttpLevelGateway(
      _httpClient,
      _apiBaseUrl,
      levelMapper,
    );

    final syncWithServer = SyncWithServerUseCase(
      levels,
      levelGateway,
      progress,
      progressGateway,
      registry,
      player,
      _connectivity,
      _syncs,
    );

    return (
      database: _database,
      variants: registry,
      progress: progress,
      savedGames: savedGames,
      levels: levels,
      sessions: sessions,
      player: player,
      sessionManager: sessionManager,
      listGames: ListGamesUseCase(
        registry,
        progress: progress,
        savedGames: savedGames,
        player: player,
      ),
      listLevels: ListLevelsUseCase(
        levels,
        progress,
        player,
        savedGames: savedGames,
      ),
      startGame: startGame,
      continueGame: ContinueGameUseCase(
        savedGames,
        levels,
        registry,
        player,
        sessionManager,
        startGame,
      ),
      retryGame: RetryGameUseCase(sessionManager, startGame),
      playNextLevel: PlayNextLevelUseCase(sessionManager, levels, startGame),
      leaveGame: LeaveGameUseCase(sessionManager, savedGames),
      applyMove: ApplyMoveUseCase(
        sessionManager,
        results,
        savedGames,
        levels,
        player,
        _clock,
      ),
      canApplyMove: CanApplyMoveUseCase(sessionManager),
      undoMove: UndoMoveUseCase(sessionManager),
      redoMove: RedoMoveUseCase(sessionManager),
      pauseGame: PauseGameUseCase(sessionManager, savedGames),
      resumeGame: ResumeGameUseCase(sessionManager),
      syncWithServer: syncWithServer,
      register: RegisterUseCase(accountGateway, player, syncWithServer),
      signIn: SignInUseCase(accountGateway, player, syncWithServer),
      signOut: SignOutUseCase(player),
      getAccount: GetAccountUseCase(player),
      getLeaderboard: GetLeaderboardUseCase(leaderboardGateway, player, 50),
      connectivity: _connectivity,
    );
  }

  /// Builds the root widget with every dependency it needs.
  Future<Widget> buildApp() async {
    final device = WidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    final preferences = KeyValuePreferencesRepository(
      _store ?? SharedPreferencesStore(SharedPreferencesAsync()),
    );
    final graph = await buildGraph();
    final home = HomeViewModel(
      graph.listGames,
      sync: graph.syncWithServer,
      getAccount: graph.getAccount,
    );
    final levelSelect = LevelSelectViewModel(graph.listLevels);
    // Whatever synced, the screens that show progress read it again (FR-12).
    _syncs.addListener(() {
      unawaited(home.load(triggerSync: false));
      unawaited(levelSelect.refresh());
    });
    SyncController(
      graph.connectivity,
      graph.syncWithServer,
      onStatusChanged: home.updateSyncStatus,
    ).start();

    return HexaBlockApp(
      settings: SettingsViewModel(
        GetPreferencesUseCase(
          preferences,
          _audio,
          _deviceLanguage ?? device.locale.languageCode,
        ),
        ChangePreferencesUseCase(preferences, _audio),
      ),
      home: home,
      levelSelect: levelSelect,
      game: GameViewModel(
        graph.startGame,
        graph.continueGame,
        graph.retryGame,
        graph.playNextLevel,
        graph.leaveGame,
        graph.applyMove,
        graph.canApplyMove,
        graph.undoMove,
        graph.redoMove,
        graph.pauseGame,
        graph.resumeGame,
        sync: graph.syncWithServer,
      ),
      account: AccountViewModel(
        graph.register,
        graph.signIn,
        graph.signOut,
        graph.getAccount,
        sync: graph.syncWithServer,
      ),
      leaderboard: LeaderboardViewModel(
        graph.getLeaderboard,
        listLevels: graph.listLevels,
      ),
      levelSelects: const {
        'hexa-fit': (
          hintKey: 'levelSelectFitHint',
          bestKey: 'levelBestFit',
          tile: FlatLevelTileLook(),
        ),
        'hexa-sort': (
          hintKey: 'levelSelectSortHint',
          bestKey: 'levelBestSort',
          tile: StackLevelTileLook(),
        ),
      },
      howTo: _howTo,
      previews: _previews,
      entryBoards: _entryBoards,
      showsSplash: showsSplash,
      defeats: const {
        'hexa-lines': (titleKey: 'noMoves', reasonKey: 'linesOverLead'),
        'hexa-sort': (titleKey: 'defeatBoardFull', reasonKey: 'sortReason'),
        'hexa-merge': (titleKey: 'noMoves', reasonKey: 'mergeOverLead'),
      },
      miniatures: const {
        'hexa-lines': RowMiniature(),
        'hexa-fit': PieceMiniature(),
        'hexa-sort': PileMiniature(),
        'hexa-merge': GoalMiniature(),
      },
      sounds: GameSounds(_audio, runs: soundRuns),
      timedGameIds: const {'hexa-fit'},
      rowGameIds: const {'hexa-lines'},
      renderer: HexBoardRenderer(1, Offset.zero),
      renderers: {
        'hexa-sort': HexBoardRenderer(
          1,
          Offset.zero,
          look: const StackTileLook(),
        ),
        'hexa-merge': HexBoardRenderer(1, Offset.zero, look: NumberTileLook()),
        'hexa-fit': HexBoardRenderer(
          1,
          Offset.zero,
          look: const OutlineTileLook(.9, tileKeyOf: BoardPalette.tileKeyOf),
        ),
      },
      topology: _topology,
    );
  }
}
