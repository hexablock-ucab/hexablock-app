import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/effects/effect_animator.dart';
import 'game/effects/fit_snap_animator.dart';
import 'game/effects/line_clear_animator.dart';
import 'game/effects/merge_swipe_animator.dart';
import 'game/effects/stack_cascade_animator.dart';
import 'hexablock_app.dart';
import 'platform/audio_manager.dart';
import 'platform/connectivity_plus_monitor.dart';
import 'platform/flutter_asset_reader.dart';
import 'platform/flutter_secure_store.dart';
import 'platform/game_audio.dart';
import 'platform/game_sounds.dart';
import 'platform/haptic_device.dart';
import 'platform/launch_appearance.dart';
import 'platform/shared_preferences_store.dart';
import 'platform/silent_audio_output.dart';
import 'platform/sound_player.dart';
import 'platform/system_clock.dart';
import 'rendering/hex_board_renderer.dart';
import 'variants/variant_presentations.dart';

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
  IPreviewRowsUseCase previewRows,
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
    IHapticDevice? haptics,
    ILaunchAppearance? launchAppearance,
  }) : _assets = assets ?? const FlutterAssetReader(),
       _audio = audio ?? const SilentAudioOutput(),
       _haptics = haptics ?? const SystemHaptics(),
       _launchAppearance = launchAppearance ?? const PhoneLaunchAppearance(),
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
  final IHapticDevice _haptics;
  final ILaunchAppearance _launchAppearance;
  final IClock _clock;
  final IRandomSource _random;
  final IHttpClient _httpClient;
  final IConnectivity _connectivity;
  final Uri _apiBaseUrl;

  /// The sounds of many pitches each game plays (spec §10.2).
  static Map<String, List<String>> get soundRuns => {
    for (final MapEntry(:key, :value) in variantPresentations().entries)
      key: value.soundRuns,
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

  /// What makes the phone of [platform] shake.
  static IHapticDevice deviceHaptics(TargetPlatform platform) =>
      platform == TargetPlatform.android
      ? const AndroidVibrator()
      : const SystemHaptics();

  /// The launch screen of [platform].
  static ILaunchAppearance deviceLaunchAppearance(TargetPlatform platform) =>
      platform == TargetPlatform.android
      ? AndroidLaunchAppearance()
      : const PhoneLaunchAppearance();

  static const int _linesBoardRadius = 4;
  static const int _mergeBoardRadius = 2;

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
          LinesPresenter(hexTopology, LineClearRule<TileColor>()),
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
    );
    final sessions = SecureSessionStore(_secureStorage ?? FlutterSecureStore());
    final player = CurrentPlayer(sessions, _clock);
    final sessionManager = SessionManager(const []);

    final results = BestResults(progress);
    final starter = GameStarter(
      registry,
      levels,
      LevelCatalogs(levels),
      progress,
      results,
      savedGames,
      _clock,
      player,
      sessionManager,
    );
    final startGame = StartGameUseCase(starter);

    final accountGateway = HttpAccountGateway(_httpClient, _apiBaseUrl, _clock);
    final progressGateway = HttpProgressGateway(_httpClient, _apiBaseUrl);
    final leaderboardGateway = HttpLeaderboardGateway(_httpClient, _apiBaseUrl);
    final levelGateway = HttpLevelGateway(
      _httpClient,
      _apiBaseUrl,
      levelMapper,
    );

    final serverSync = ServerSync(
      LevelDownloader(levels, levelGateway, registry),
      GuestProgressMigration(progress, registry),
      GameProgressSync(progress, progressGateway),
      progress,
      registry,
      player,
      _connectivity,
      _syncs,
    );
    final syncWithServer = SyncWithServerUseCase(serverSync);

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
        LevelCatalogs(levels),
        progress,
        player,
        savedGames: savedGames,
      ),
      startGame: startGame,
      continueGame: ContinueGameUseCase(
        savedGames,
        levels,
        LevelCatalogs(levels),
        registry,
        player,
        sessionManager,
        starter,
      ),
      retryGame: RetryGameUseCase(sessionManager, starter),
      playNextLevel: PlayNextLevelUseCase(
        sessionManager,
        LevelCatalogs(levels),
        starter,
      ),
      leaveGame: LeaveGameUseCase(
        sessionManager,
        savedGames,
        GameKeeper(sessionManager, savedGames),
      ),
      applyMove: ApplyMoveUseCase(
        sessionManager,
        GameClosing(
          sessionManager,
          results,
          savedGames,
          LevelCatalogs(levels),
          player,
          _clock,
        ),
      ),
      canApplyMove: CanApplyMoveUseCase(sessionManager),
      previewRows: PreviewRowsUseCase(sessionManager),
      undoMove: UndoMoveUseCase(sessionManager),
      redoMove: RedoMoveUseCase(sessionManager),
      pauseGame: PauseGameUseCase(
        sessionManager,
        GameKeeper(sessionManager, savedGames),
      ),
      resumeGame: ResumeGameUseCase(sessionManager),
      syncWithServer: syncWithServer,
      register: RegisterUseCase(accountGateway, player, serverSync),
      signIn: SignInUseCase(accountGateway, player, serverSync),
      signOut: SignOutUseCase(player),
      getAccount: GetAccountUseCase(player),
      getLeaderboard: GetLeaderboardUseCase(
        leaderboardGateway,
        player,
        _clock,
        LeaderboardMemory(),
        50,
      ),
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

    final leaderboard = LeaderboardViewModel(
      graph.getLeaderboard,
      gameId: graph.variants.all().first.gameId,
      listLevels: graph.listLevels,
    );
    // A ranking shown from memory is asked again when the network returns.
    graph.connectivity.whenOnline(
      () => unawaited(leaderboard.refreshIfOutdated()),
    );

    final variants = variantPresentations();

    final settings = SettingsViewModel(
      GetPreferencesUseCase(
        preferences,
        _audio,
        _deviceLanguage ?? device.locale.languageCode,
      ),
      ChangePreferencesUseCase(preferences, _audio),
    );
    settings.addListener(
      () => _launchAppearance.follow(settings.current.theme),
    );
    // Read before the first frame, so the app never starts with the theme or
    // the language of the phone when the player chose another. A read that
    // fails starts it as on a first launch.
    await settings.load().catchError(
      (Object error) => debugPrint('preferences: $error'),
    );

    return HexaBlockApp(
      settings: settings,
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
        graph.previewRows,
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
      leaderboard: leaderboard,
      variants: variants,
      showsSplash: showsSplash,
      sounds: GameSounds(_audio, runs: soundRuns),
      haptics: _haptics,
      renderer: HexBoardRenderer(1, Offset.zero),
      renderers: {
        for (final MapEntry(:key, :value) in variants.entries)
          if (value.tileLook case final look?)
            key: HexBoardRenderer(1, Offset.zero, look: look),
      },
      topology: _topology,
      animators: const StandardAnimators(),
    );
  }
}

/// The motions this build of the game plays: a new mechanic registers its
/// animator here.
class StandardAnimators implements IAnimatorCatalog {
  /// The catalog of the four variants.
  const StandardAnimators();

  @override
  List<EffectAnimator> animatorsFor(IAnimationHost host) => [
    StackCascadeAnimator(host),
    LineClearAnimator(host),
    FitSnapAnimator(host),
    MergeSwipeAnimator(host),
  ];
}
