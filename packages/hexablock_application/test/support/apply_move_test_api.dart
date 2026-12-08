import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import 'in_memory_ports.dart';
import 'progress_mother.dart';

/// Testing API for Layer 2 sessions and gameplay use cases (AGENTS.md §5).
///
/// Wires the real Layer 1 engine factories for all four variants (Fit, Sort,
/// Lines, Merge) behind pure-Dart test presenters, codecs and in-memory ports.
class ApplyMoveTestApi {
  /// Builds the testing API with seeded levels and all four variant modules.
  ApplyMoveTestApi() {
    clock = FakeClock();
    progress = InMemoryProgressRepository();
    levels = InMemoryLevelRepository();
    savedGames = InMemorySavedGameRepository();
    sessionStore = InMemorySessionStore();
    player = CurrentPlayer(sessionStore, clock);
    audioListener = RecordingSessionListener();
    screenListener = RecordingSessionListener();
    sessions = SessionManager([audioListener]);
    registry = VariantRegistry()
      ..register(FitTestModule(clock))
      ..register(SortTestModule())
      ..register(LinesTestModule())
      ..register(MergeTestModule());

    levels.seedBundled('hexa-fit', [
      (header: ProgressMother.levelHeader('hexa-fit', 1), document: 'fit-001'),
      (
        header: ProgressMother.levelHeader('hexa-fit', 2, difficulty: 2),
        document: 'fit-002',
      ),
    ]);
    levels.seedBundled('hexa-sort', [
      (
        header: ProgressMother.levelHeader('hexa-sort', 1),
        document: 'sort-win',
      ),
      (
        header: ProgressMother.levelHeader('hexa-sort', 2, difficulty: 2),
        document: 'sort-lose',
      ),
    ]);

    listGames = ListGamesUseCase(
      registry,
      progress: progress,
      savedGames: savedGames,
      player: player,
    );
    listLevels = ListLevelsUseCase(
      levels,
      progress,
      player,
      savedGames: savedGames,
    );
    startGame = StartGameUseCase(
      registry,
      levels,
      progress,
      savedGames,
      clock,
      player,
      sessions,
    );
    continueGame = ContinueGameUseCase(
      savedGames,
      levels,
      registry,
      sessions,
      startGame,
    );
    retryGame = RetryGameUseCase(sessions, startGame);
    playNextLevel = PlayNextLevelUseCase(sessions, levels, startGame);
    leaveGame = LeaveGameUseCase(sessions, savedGames);
    applyMove = ApplyMoveUseCase(
      sessions,
      progress,
      savedGames,
      levels,
      player,
      clock,
    );
    undoMove = UndoMoveUseCase(sessions);
    redoMove = RedoMoveUseCase(sessions);
    pauseGame = PauseGameUseCase(sessions, savedGames);
    resumeGame = ResumeGameUseCase(sessions);
  }

  /// Controllable clock double.
  late final FakeClock clock;

  /// In-memory progress repository double.
  late final InMemoryProgressRepository progress;

  /// In-memory level repository double.
  late final InMemoryLevelRepository levels;

  /// In-memory saved game repository double.
  late final InMemorySavedGameRepository savedGames;

  /// In-memory auth session store double.
  late final InMemorySessionStore sessionStore;

  /// Real [CurrentPlayer] service.
  late final CurrentPlayer player;

  /// App-wide listener (simulates audio).
  late final RecordingSessionListener audioListener;

  /// Screen output boundary listener.
  late final RecordingSessionListener screenListener;

  /// Single-scope [SessionManager].
  late final SessionManager sessions;

  /// Registry holding all four variant test modules.
  late final VariantRegistry registry;

  /// Use cases under test.
  late final IListGamesUseCase listGames;
  late final IListLevelsUseCase listLevels;
  late final IStartGameUseCase startGame;
  late final IContinueGameUseCase continueGame;
  late final IRetryGameUseCase retryGame;
  late final IPlayNextLevelUseCase playNextLevel;
  late final ILeaveGameUseCase leaveGame;
  late final IApplyMoveUseCase applyMove;
  late final IUndoMoveUseCase undoMove;
  late final IRedoMoveUseCase redoMove;
  late final IPauseGameUseCase pauseGame;
  late final IResumeGameUseCase resumeGame;

  /// Starts [gameId] at [levelId] and returns its [StartResult].
  Future<StartResult> whenPlayerStarts(String gameId, {String levelId = ''}) =>
      startGame.execute(gameId, levelId, screenListener);

  /// The player played [gameId] (at [levelId] for a level game) and left
  /// it, so a game that saves keeps its game in progress.
  Future<void> givenPlayedAndLeft(String gameId, {String levelId = ''}) async {
    await startGame.execute(gameId, levelId, screenListener);
    await leaveGame.execute();
  }

  /// The player continues [gameId] and gets its [StartResult].
  Future<StartResult> whenPlayerContinues(String gameId) =>
      continueGame.execute(gameId, screenListener);

  /// Asserts that the active session and [result] both name [gameId] and
  /// [levelId].
  void thenPlaying(StartResult result, String gameId, {String levelId = ''}) {
    expect([result.gameId, result.levelId], [gameId, levelId]);
    expect(
      [sessions.active.gameId, sessions.active.levelId],
      [gameId, levelId],
    );
  }

  /// Submits [intent] through [ApplyMoveUseCase].
  Future<MoveResult> whenPlayerActs(PlayerIntent intent) =>
      applyMove.execute(intent);

  /// Asserts that both the screen and app-wide listener received updates.
  void thenBothListenersReceivedUpdates() {
    expect(screenListener.updates, isNotEmpty);
    expect(audioListener.updates.length, screenListener.updates.length);
  }
}

/// In-memory state codec storing live states behind opaque string keys.
class InMemoryStateCodec<TState> implements IStateCodec<TState> {
  final Map<String, TState> _store = {};
  var _nextId = 0;

  @override
  String encode(TState state) {
    final key = 'saved-${_nextId++}';
    _store[key] = state;
    return key;
  }

  @override
  TState decode(String payload) =>
      _store[payload] ?? (throw StateError('unknown payload "$payload"'));
}

/// Codec that always returns an empty payload, for testing invariants.
class EmptyPayloadCodec<TState> implements IStateCodec<TState> {
  @override
  String encode(TState state) => '';

  @override
  TState decode(String payload) => throw UnimplementedError();
}

List<int> _coords(Coordinate at) => [
  for (var i = 0; i < at.dimension; i++) at.component(i),
];

class _FitTestPresenter implements IVariantPresenter<FitMove, FitState> {
  const _FitTestPresenter();

  @override
  bool understands(PlayerIntent intent) =>
      intent.gesture == Gesture.drop ||
      intent.gesture == Gesture.rotate ||
      intent.gesture == Gesture.lift;

  @override
  FitMove toMove(PlayerIntent intent, FitState state) =>
      switch (intent.gesture) {
        Gesture.drop => PlaceFitPiece(intent.slot, Coordinate(intent.cell)),
        Gesture.rotate => RotateFitPiece(intent.slot, 1),
        Gesture.lift => RemoveFitPiece(
          state.board.cellAt(Coordinate(intent.cell)),
        ),
        _ => throw StateError('unsupported gesture ${intent.gesture}'),
      };

  @override
  SessionView present(FitState state, PhaseKind phase) => SessionView(
    BoardView([
      for (final at in state.board.coordinates)
        CellView(
          _coords(at),
          state.board.isEmptyAt(at) ? const [] : ['p${state.board.cellAt(at)}'],
          '',
          const [],
        ),
    ]),
    [
      for (final piece in state.freePieces)
        PieceView(piece.id, [
          for (final cell in piece.cells) _coords(cell),
        ], 'p${piece.id}'),
    ],
    [(labelKey: 'statMoves', value: '${state.moves}')],
    phase,
    false,
    false,
    false,
    0,
    TrayUse.pickAndRotate,
    const [],
  );

  @override
  Notice noticeOf(List<GameEvent> events, FitState state) =>
      (key: '', args: const {});
}

class _SortTestPresenter implements IVariantPresenter<SortMove, SortState> {
  const _SortTestPresenter();

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.tap;

  @override
  SortMove toMove(PlayerIntent intent, SortState state) =>
      (at: Coordinate(intent.cell));

  @override
  SessionView present(SortState state, PhaseKind phase) => SessionView(
    BoardView([
      for (final at in state.board.coordinates)
        CellView(
          _coords(at),
          state.board.isEmptyAt(at)
              ? const []
              : [for (final c in state.board.cellAt(at).tiles) c.name],
          '',
          const [],
        ),
    ]),
    const [],
    [
      (labelKey: 'statGoals', value: '${state.goals}'),
      (labelKey: 'statMoves', value: '${state.moves}'),
    ],
    phase,
    false,
    false,
    false,
    0,
    TrayUse.given,
    const [],
  );

  @override
  Notice noticeOf(List<GameEvent> events, SortState state) =>
      (key: '', args: const {});
}

class _LinesTestPresenter implements IVariantPresenter<LinesMove, LinesState> {
  const _LinesTestPresenter();

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.drop;

  @override
  LinesMove toMove(PlayerIntent intent, LinesState state) =>
      (slot: intent.slot, at: Coordinate(intent.cell));

  @override
  SessionView present(LinesState state, PhaseKind phase) => SessionView(
    BoardView([
      for (final at in state.board.coordinates)
        CellView(
          _coords(at),
          state.board.isEmptyAt(at) ? const [] : [state.board.cellAt(at).name],
          '',
          const [],
        ),
    ]),
    [
      for (final entry in state.offered.entries)
        PieceView(entry.key, [
          for (final cell in entry.value.cells) _coords(cell),
        ], entry.value.color.name),
    ],
    [(labelKey: 'statScore', value: '${state.score}')],
    phase,
    false,
    false,
    false,
    0,
    TrayUse.pick,
    const [],
  );

  @override
  Notice noticeOf(List<GameEvent> events, LinesState state) =>
      (key: '', args: const {});
}

class _MergeTestPresenter implements IVariantPresenter<MergeMove, MergeState> {
  const _MergeTestPresenter();

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.swipe;

  @override
  MergeMove toMove(PlayerIntent intent, MergeState state) =>
      (direction: intent.direction);

  @override
  SessionView present(MergeState state, PhaseKind phase) => SessionView(
    BoardView([
      for (final at in state.board.coordinates)
        CellView(
          _coords(at),
          state.board.isEmptyAt(at)
              ? const []
              : ['merge-${state.board.cellAt(at).value}'],
          state.board.isEmptyAt(at) ? '' : '${state.board.cellAt(at).value}',
          const [],
        ),
    ]),
    const [],
    [(labelKey: 'statScore', value: '${state.score}')],
    phase,
    false,
    false,
    false,
    0,
    TrayUse.none,
    const [],
  );

  @override
  Notice noticeOf(List<GameEvent> events, MergeState state) =>
      (key: '', args: const {});
}

/// Real-engine Hexa Fit test module.
class FitTestModule implements IVariantModule {
  /// Creates the module using [clock] for the stopwatch.
  FitTestModule(this._clock, {this.savesGames = true});

  final IClock _clock;
  final InMemoryStateCodec<FitState> _codec = InMemoryStateCodec();

  @override
  String get gameId => 'hexa-fit';

  @override
  String get nameKey => 'gameFit';

  @override
  String get rulesKey => 'homeFitDescription';

  @override
  bool get hasLevels => true;

  @override
  final bool savesGames;

  FitLevel _level(String levelDocument) {
    final number = levelDocument == 'fit-002' ? 2 : 1;
    final header = ProgressMother.levelHeader(gameId, number);
    final topologies = TopologyRegistry()..register(HexTopology());
    return FitLevelBuilder(topologies)
        .withHeader(header)
        .withTopology('hex')
        .withFigure([
          Coordinate([0, 0]),
          Coordinate([1, 0]),
          Coordinate([0, 1]),
        ])
        .withPiece([
          Coordinate([0, 0]),
          Coordinate([1, 0]),
        ])
        .withPiece([
          Coordinate([0, 0]),
        ])
        .withPar(2, 30)
        .build();
  }

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final number = levelDocument == 'fit-002' ? 2 : 1;
    final header = ProgressMother.levelHeader(gameId, number);
    final assembled = const GameAssembler().newGame(
      HexaFitFactory(_level(levelDocument), _clock),
    );
    return GameSession<int, FitMove, FitState>(
      gameId,
      header.id,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _FitTestPresenter(),
      savesGames ? _codec : null,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    if (!savesGames) {
      throw StateError('Hexa Fit does not support saved games');
    }
    final restored = _codec.decode(saved.payload);
    final assembled = const GameAssembler().resumeGame(
      HexaFitFactory(_level(levelDocument), _clock),
      restored,
    );
    return GameSession<int, FitMove, FitState>(
      gameId,
      saved.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _FitTestPresenter(),
      _codec,
    );
  }

  @override
  bool checkLevel(String document) => document.startsWith('fit-');

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      (candidate.stats['stars'] ?? 0) > (best.stats['stars'] ?? 0);
}

/// Real-engine Hexa Sort test module.
class SortTestModule implements IVariantModule {
  final InMemoryStateCodec<SortState> _codec = InMemoryStateCodec();

  @override
  String get gameId => 'hexa-sort';

  @override
  String get nameKey => 'gameSort';

  @override
  String get rulesKey => 'homeSortDescription';

  @override
  bool get hasLevels => true;

  @override
  bool get savesGames => true;

  SortLevel _level(String levelDocument, int seed) {
    final isLose = levelDocument == 'sort-lose';
    final header = ProgressMother.levelHeader(gameId, isLose ? 2 : 1);
    final topologies = TopologyRegistry()..register(HexTopology());
    return SortLevelBuilder(topologies)
        .withHeader(header)
        .withTopology('hex')
        .withBoard(1)
        .withGoal(isLose ? 2 : 1)
        .withTray(seed, [TileColor.values[0], TileColor.values[1]], 3, 5)
        .withThresholds(10, 5)
        .build();
  }

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final isLose = levelDocument == 'sort-lose';
    final header = ProgressMother.levelHeader(gameId, isLose ? 2 : 1);
    final level = _level(levelDocument, seed);
    final factory = HexaSortFactory(level, TestRandomSource(seed));
    const c = TileColor.values;
    final source = isLose
        ? FixedPieceSource<ColorStack>([
            ColorStack([c[0]]),
            ColorStack([c[1]]),
            ColorStack([c[2]]),
            ColorStack([c[3]]),
            ColorStack([c[4]]),
            ColorStack([c[5]]),
            ColorStack([c[0]]),
            ColorStack([c[1]]),
          ])
        : FixedPieceSource<ColorStack>([
            ColorStack(List.filled(5, c[0])),
            ColorStack(List.filled(5, c[0])),
            ColorStack([c[1]]),
          ]);
    final initial = SortState.start(factory.createBoard(), source);
    final assembled = const GameAssembler().resumeGame(factory, initial);
    return GameSession<ColorStack, SortMove, SortState>(
      gameId,
      header.id,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _SortTestPresenter(),
      _codec,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    final restored = _codec.decode(saved.payload);
    final level = _level(levelDocument, 0);
    final assembled = const GameAssembler().resumeGame(
      HexaSortFactory(level, TestRandomSource(0)),
      restored,
    );
    return GameSession<ColorStack, SortMove, SortState>(
      gameId,
      saved.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _SortTestPresenter(),
      _codec,
    );
  }

  @override
  bool checkLevel(String document) => document.startsWith('sort-');

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      (candidate.stats['stars'] ?? 0) > (best.stats['stars'] ?? 0);
}

/// Real-engine Hexa Lines test module with save/resume codec.
class LinesTestModule implements IVariantModule {
  /// When [forceQuickLoss] is true, uses a 4-cell piece on a 7-cell board so
  /// placing one piece immediately triggers game over.
  LinesTestModule({this.forceQuickLoss = false});

  /// Configures whether the piece catalog triggers a 1-move loss.
  bool forceQuickLoss;

  final InMemoryStateCodec<LinesState> _codec = InMemoryStateCodec();

  @override
  String get gameId => 'hexa-lines';

  @override
  String get nameKey => 'gameLines';

  @override
  String get rulesKey => 'homeLinesDescription';

  @override
  bool get hasLevels => false;

  @override
  bool get savesGames => true;

  HexaLinesFactory _factory(int seed) {
    final topology = HexTopology();
    final piece = forceQuickLoss
        ? LinesPiece(
            Shape({
              Coordinate([0, 0]),
              Coordinate([1, 0]),
              Coordinate([0, 1]),
              Coordinate([-1, 1]),
            }, topology),
            TileColor.red,
          )
        : LinesPiece(
            Shape({
              Coordinate([0, 0]),
            }, topology),
            TileColor.red,
          );
    return HexaLinesFactory([piece], seed, TestRandomSource(seed), topology, 1);
  }

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final assembled = const GameAssembler().newGame(_factory(seed));
    return GameSession<TileColor, LinesMove, LinesState>(
      gameId,
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _LinesTestPresenter(),
      _codec,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    final restored = _codec.decode(saved.payload);
    final assembled = const GameAssembler().resumeGame(_factory(0), restored);
    return GameSession<TileColor, LinesMove, LinesState>(
      gameId,
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _LinesTestPresenter(),
      _codec,
    );
  }

  @override
  bool checkLevel(String document) => false;

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      const HighScoreProgress().isBetter(candidate, best);
}

/// Real-engine Hexa Merge test module with single-step undo and save/resume.
class MergeTestModule implements IVariantModule {
  final InMemoryStateCodec<MergeState> _codec = InMemoryStateCodec();

  @override
  String get gameId => 'hexa-merge';

  @override
  String get nameKey => 'gameMerge';

  @override
  String get rulesKey => 'homeMergeDescription';

  @override
  bool get hasLevels => false;

  @override
  bool get savesGames => true;

  HexaMergeFactory _factory(int seed) =>
      HexaMergeFactory(seed, TestRandomSource(seed), HexTopology(), 1);

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final assembled = const GameAssembler().newGame(_factory(seed));
    return GameSession<NumberTile, MergeMove, MergeState>(
      gameId,
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _MergeTestPresenter(),
      _codec,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    final restored = _codec.decode(saved.payload);
    final assembled = const GameAssembler().resumeGame(_factory(0), restored);
    return GameSession<NumberTile, MergeMove, MergeState>(
      gameId,
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _MergeTestPresenter(),
      _codec,
    );
  }

  @override
  bool checkLevel(String document) => false;

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      const HighScoreProgress().isBetter(candidate, best);
}
