import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'common/how_to_play.dart';
import 'game/preview_game.dart';
import 'hexablock_app.dart';
import 'platform/flutter_asset_reader.dart';
import 'platform/flutter_secure_store.dart';
import 'platform/shared_preferences_store.dart';
import 'platform/silent_audio_output.dart';
import 'platform/system_clock.dart';

/// The wired Layer 2/3 graph assembled by [CompositionRoot] (ADR-0003,
/// ADR-0012).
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
  IUndoMoveUseCase undoMove,
  IRedoMoveUseCase redoMove,
  IPauseGameUseCase pauseGame,
  IResumeGameUseCase resumeGame,
});

/// The only place that creates and wires the objects of the app.
///
/// Dependencies are wired by hand, with no dependency injection or state
/// management library (ADR-0003, ADR-0007, ADR-0012). Tests pass in-memory
/// ports.
class CompositionRoot {
  /// Creates the root; optional ports replace the device's defaults for tests.
  CompositionRoot({
    this.store,
    this.secureStorage,
    this.database,
    IAssetReader? assets,
    IAudioOutput? audio,
    IClock? clock,
    IRandomSource? random,
    this.deviceLanguage,
  }) : _assets = assets ?? const FlutterAssetReader(),
       _audio = audio ?? const SilentAudioOutput(),
       _clock = clock ?? const SystemClock(),
       _random = random ?? Mulberry32(0);

  /// Where preferences are kept; null means the device's `shared_preferences`.
  final IKeyValueStore? store;

  /// Where auth sessions are kept; null means `flutter_secure_storage`.
  final ISecureStorage? secureStorage;

  /// Local SQLite database; null opens an in-memory database.
  final AppDatabase? database;

  /// The phone's language code; null means the device's.
  final String? deviceLanguage;

  final IAssetReader _assets;
  final IAudioOutput _audio;
  final IClock _clock;
  final IRandomSource _random;

  static const int _linesBoardRadius = 4;
  static const int _mergeBoardRadius = 2;

  /// How each game is played (FR-17, mockups 19 to 19d); only Hexa Fit has
  /// a clock to stop and a stars rule to tell.
  static const Map<String, HowToPlay> _howTo = {
    'hexa-lines': (
      gameId: 'hexa-lines',
      nameKey: 'gameLines',
      stepKeys: ['howToLinesStep1', 'howToLinesStep2', 'howToLinesStep3'],
      starsKey: '',
      stopsClock: false,
    ),
    'hexa-fit': (
      gameId: 'hexa-fit',
      nameKey: 'gameFit',
      stepKeys: ['howToFitStep1', 'howToFitStep2', 'howToFitStep3'],
      starsKey: 'howToFitStars',
      stopsClock: true,
    ),
    'hexa-sort': (
      gameId: 'hexa-sort',
      nameKey: 'gameSort',
      stepKeys: ['howToSortStep1', 'howToSortStep2', 'howToSortStep3'],
      starsKey: '',
      stopsClock: false,
    ),
    'hexa-merge': (
      gameId: 'hexa-merge',
      nameKey: 'gameMerge',
      stepKeys: ['howToMergeStep1', 'howToMergeStep2', 'howToMergeStep3'],
      starsKey: '',
      stopsClock: false,
    ),
  };

  /// Assembles Layer 3 repositories, all four variant modules and Layer 2
  /// gameplay use cases (ADR-0012).
  ApplicationGraph buildGraph() {
    final db = database ?? AppDatabase.inMemory();
    final hexTopology = HexTopology();
    final topologies = TopologyRegistry()..register(hexTopology);
    const levelMapper = LevelMapper();
    final linesCatalog = defaultLinesCatalog(hexTopology);

    final registry = VariantRegistry()
      ..register(
        HexaLinesModule(
          linesCatalog,
          _random,
          hexTopology,
          _linesBoardRadius,
          const LinesPresenter(),
          LinesStateMapper(hexTopology, _random, linesCatalog),
        ),
      )
      ..register(
        HexaFitModule(
          FitLevelMapper(topologies, levelMapper),
          _clock,
          const FitPresenter(),
        ),
      )
      ..register(
        HexaSortModule(
          SortLevelMapper(topologies, levelMapper),
          _random,
          const SortPresenter(),
        ),
      )
      ..register(
        HexaMergeModule(
          _random,
          hexTopology,
          _mergeBoardRadius,
          const MergePresenter(),
          MergeStateMapper(hexTopology, _random),
        ),
      );

    final levels = DriftLevelRepository(_assets, db, levelMapper);
    final savedGames = DriftSavedGameRepository(db);
    final progress = DriftProgressRepository(
      db,
      const ProgressRowMapper(),
      variants: registry,
    );
    final sessions = SecureSessionStore(secureStorage ?? FlutterSecureStore());
    final player = CurrentPlayer(sessions, _clock);
    final sessionManager = SessionManager();

    final startGame = StartGameUseCase(
      registry,
      levels,
      progress,
      savedGames,
      _clock,
      player,
      sessionManager,
    );

    return (
      database: db,
      variants: registry,
      progress: progress,
      savedGames: savedGames,
      levels: levels,
      sessions: sessions,
      player: player,
      sessionManager: sessionManager,
      listGames: ListGamesUseCase(registry),
      listLevels: ListLevelsUseCase(levels, progress, player),
      startGame: startGame,
      continueGame: ContinueGameUseCase(
        savedGames,
        registry,
        sessionManager,
        startGame,
      ),
      retryGame: RetryGameUseCase(sessionManager, startGame),
      playNextLevel: PlayNextLevelUseCase(sessionManager, levels, startGame),
      leaveGame: LeaveGameUseCase(sessionManager, savedGames),
      applyMove: ApplyMoveUseCase(
        sessionManager,
        progress,
        savedGames,
        levels,
        player,
        _clock,
      ),
      undoMove: UndoMoveUseCase(sessionManager),
      redoMove: RedoMoveUseCase(sessionManager),
      pauseGame: PauseGameUseCase(sessionManager, savedGames),
      resumeGame: ResumeGameUseCase(sessionManager),
    );
  }

  /// Builds the root widget with every dependency it needs.
  Widget buildApp() {
    final device = WidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    final preferences = KeyValuePreferencesRepository(
      store ?? SharedPreferencesStore(SharedPreferencesAsync()),
    );
    final graph = buildGraph();
    return HexaBlockApp(
      settings: SettingsViewModel(
        GetPreferencesUseCase(
          preferences,
          _audio,
          deviceLanguage ?? device.locale.languageCode,
        ),
        ChangePreferencesUseCase(preferences, _audio),
      ),
      home: HomeViewModel(graph.listGames),
      previews: _previews(),
      howTo: _howTo,
    );
  }

  /// The level games the screen can already play, until T3 wires the unified
  /// game screen to [ApplicationGraph].
  Map<String, PreviewLevels> _previews() {
    final topologies = TopologyRegistry()..register(HexTopology());
    const levels = LevelMapper();
    String file(String game, int level) =>
        'assets/levels/$game/$game-${level.toString().padLeft(3, '0')}.json';
    return {
      'hexa-fit': (
        levelCount: 15,
        hintKey: 'levelSelectFitHint',
        open: (level) async {
          final fit = FitLevelMapper(
            topologies,
            levels,
          ).toLevel(await _assets.readText(file('hexa-fit', level)));
          return EnginePreviewGame(
            const GameAssembler().newGame(HexaFitFactory(fit, _clock)),
            const FitPresenter(),
            _clock,
          );
        },
      ),
      'hexa-sort': (
        levelCount: 10,
        hintKey: 'levelSelectSortHint',
        open: (level) async {
          final sort = SortLevelMapper(
            topologies,
            levels,
          ).toLevel(await _assets.readText(file('hexa-sort', level)));
          return EnginePreviewGame(
            const GameAssembler().newGame(HexaSortFactory(sort, _random)),
            const SortPresenter(),
            _clock,
          );
        },
      ),
    };
  }
}
