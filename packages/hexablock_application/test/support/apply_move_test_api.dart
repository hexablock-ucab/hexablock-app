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
      LevelCatalogs(levels),
      progress,
      player,
      savedGames: savedGames,
    );
    final results = BestResults(progress);
    final starter = GameStarter(
      registry,
      levels,
      LevelCatalogs(levels),
      progress,
      results,
      savedGames,
      clock,
      player,
      sessions,
    );
    startGame = StartGameUseCase(starter);
    continueGame = ContinueGameUseCase(
      savedGames,
      levels,
      LevelCatalogs(levels),
      registry,
      player,
      sessions,
      starter,
    );
    retryGame = RetryGameUseCase(sessions, starter);
    playNextLevel = PlayNextLevelUseCase(
      sessions,
      LevelCatalogs(levels),
      starter,
    );
    leaveGame = LeaveGameUseCase(
      sessions,
      savedGames,
      GameKeeper(sessions, savedGames),
    );
    applyMove = ApplyMoveUseCase(
      sessions,
      GameClosing(
        sessions,
        results,
        savedGames,
        LevelCatalogs(levels),
        player,
        clock,
      ),
    );
    canApplyMove = CanApplyMoveUseCase(sessions);
    undoMove = UndoMoveUseCase(sessions);
    redoMove = RedoMoveUseCase(sessions);
    pauseGame = PauseGameUseCase(sessions, GameKeeper(sessions, savedGames));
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
  late final ICanApplyMoveUseCase canApplyMove;
  late final IUndoMoveUseCase undoMove;
  late final IRedoMoveUseCase redoMove;
  late final IPauseGameUseCase pauseGame;
  late final IResumeGameUseCase resumeGame;

  /// Starts [gameId] at [levelId] and returns its [StartResult].
  Future<StartResult> whenPlayerStarts(String gameId, {String levelId = ''}) =>
      startGame.execute(gameId, levelId, screenListener);

  /// The account [userId] is signed in on the phone.
  Future<void> givenSignedInAs(String userId) => sessionStore.keep(
    AuthSession(
      userId,
      userId,
      'token-$userId',
      clock.now.add(const Duration(days: 1)),
    ),
  );

  /// The player signed out, so the guest plays.
  Future<void> givenSignedOut() => sessionStore.clear();

  /// Whether the home screen offers a saved game of [gameId] to the player.
  Future<bool> whenPlayerSeesASavedGame(String gameId) async =>
      (await listGames.execute())
          .singleWhere((game) => game.gameId == gameId)
          .hasSavedGame;

  /// The player played [gameId] (at [levelId] for a level game) and left
  /// it, so a game that saves keeps its game in progress.
  Future<void> givenPlayedAndLeft(String gameId, {String levelId = ''}) async {
    await startGame.execute(gameId, levelId, screenListener);
    await _whenPlayerMakesAMove(gameId);
    await leaveGame.execute();
  }

  Future<void> _whenPlayerMakesAMove(String gameId) async {
    switch (gameId) {
      case 'hexa-merge':
        await whenPlayerSwipesUntilTilesMove();
      case 'hexa-fit':
        await whenPlayerActs(PlayerIntent.rotate(0));
      default:
        await whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
    }
  }

  /// The id of the game that Continue offers; empty when it offers none.
  Future<String> whenPlayerSeesTheGameToContinue() async => [
    for (final game in await listGames.execute())
      if (game.isLastPlayed) game.gameId,
  ].join();

  /// What [bestScoreOf] answers when no score is stored.
  static const int noScore = -1;

  /// The score on screen.
  int get scoreShown => sessions.active.resultAt(clock.now).stats['score']!;

  /// A Hexa Lines game with points was left; answers its score.
  Future<int> givenALinesGameLeftWithItsScore() async {
    await givenALinesLineCleared();
    final score = scoreShown;
    await leaveGame.execute();
    return score;
  }

  /// The guest already has a synchronized best [score] in [gameId].
  Future<void> givenABestScoreOf(String gameId, int score) async {
    await progress.save(
      ProgressOwner.guest(),
      ProgressMother.endlessScore(gameId, score),
    );
    await progress.clearPending(ProgressOwner.guest(), gameId);
  }

  /// The stored best score of [account] in [gameId], of the guest without
  /// one; [noScore] when there is none.
  Future<int> bestScoreOf(String gameId, {String account = ''}) async {
    final owner = account.isEmpty
        ? ProgressOwner.guest()
        : ProgressOwner.account(account);
    return await progress.hasBest(owner, gameId, '')
        ? (await progress.bestOf(owner, gameId, '')).best.stats['score']!
        : noScore;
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

  /// Asserts that the account [userId] keeps a saved game of [gameId].
  Future<void> thenTheSavedGameBelongsTo(String gameId, String userId) async {
    final owner = ProgressOwner.account(userId);
    expect(await savedGames.hasSaved(owner, gameId), isTrue);
  }

  /// Asserts that the account [userId] has no saved game of [gameId].
  Future<void> thenHoldsNoSavedGame(String gameId, String userId) async {
    final owner = ProgressOwner.account(userId);
    expect(await savedGames.hasSaved(owner, gameId), isFalse);
  }

  /// Asserts that no cell of the active board holds a piece.
  void thenTheBoardIsEmpty() {
    final cells = sessions.active.view.board.cells;
    expect(cells.every((cell) => cell.fills.isEmpty), isTrue);
  }

  /// Submits [intent] through [ApplyMoveUseCase].
  Future<MoveResult> whenPlayerActs(PlayerIntent intent) =>
      applyMove.execute(intent);

  // Hexa Fit: level 1 is a three-cell figure, piece 0 covers two cells and
  // piece 1 one; dropping 0 at [0, 0] and 1 at [0, 1] covers it.

  /// The first Hexa Fit level is open.
  Future<void> givenAFitLevelStarted() async {
    await whenPlayerStarts('hexa-fit', levelId: 'hexa-fit-001');
  }

  /// The first Hexa Fit level is open and piece 0 was turned once.
  Future<void> givenAFitPieceRotated() async {
    await givenAFitLevelStarted();
    await whenPlayerActs(PlayerIntent.rotate(0));
  }

  /// The turn of piece 0 was undone.
  Future<void> givenAFitRotationUndone() async {
    await givenAFitPieceRotated();
    undoMove.execute();
  }

  /// The turn of piece 0 was undone and redone.
  Future<void> givenAFitRotationRedone() async {
    await givenAFitRotationUndone();
    redoMove.execute();
  }

  /// Piece 0 lies on [0, 0] after five seconds of play.
  Future<void> givenAFitPiecePlaced() async {
    await givenAFitLevelStarted();
    await whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
    clock.advance(const Duration(seconds: 5));
  }

  /// The level was paused after five seconds of play, and ten seconds went
  /// by in the pause.
  Future<void> givenAFitGamePaused() async {
    await givenAFitPiecePlaced();
    await pauseGame.execute();
    clock.advance(const Duration(seconds: 10));
  }

  /// The paused level was resumed.
  Future<void> givenAFitGameResumed() async {
    await givenAFitGamePaused();
    resumeGame.execute();
  }

  /// After the pause, piece 0 was lifted, dropped back on [0, 0], and three
  /// more seconds went by: piece 1 alone is left.
  Future<void> givenAFitLevelOnePieceFromWinning() async {
    await givenAFitGameResumed();
    await whenPlayerActs(PlayerIntent.lift([0, 0]));
    await whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
    clock.advance(const Duration(seconds: 3));
  }

  /// The first Hexa Fit level was won after eight seconds of play.
  Future<MoveResult> givenAFitLevelWon() async {
    await givenAFitLevelOnePieceFromWinning();
    return whenPlayerWinsTheFitLevel();
  }

  /// The player drops the last piece, 1, on [0, 1].
  Future<MoveResult> whenPlayerWinsTheFitLevel() =>
      whenPlayerActs(PlayerIntent.drop(1, [0, 1]));

  // Hexa Sort: level 1 offers two stacks of five reds, so two taps side by
  // side remove a block and win; level 2 offers single tiles of six colors.

  /// The first Hexa Sort level is open and one stack lies on [0, 0].
  Future<void> givenASortStackPlaced() async {
    await whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-001');
    await whenPlayerActs(PlayerIntent.tap([0, 0]));
  }

  /// The first Hexa Sort level was won.
  Future<MoveResult> givenASortLevelWon() async {
    await givenASortStackPlaced();
    return whenPlayerCompletesTheSortGoal();
  }

  /// The player places the second stack next to the first.
  Future<MoveResult> whenPlayerCompletesTheSortGoal() =>
      whenPlayerActs(PlayerIntent.tap([1, 0]));

  /// The player taps every cell of the board, in order, until the game ends,
  /// and gets the result of the last tap.
  Future<MoveResult> whenPlayerFillsTheBoard() async {
    var last = MoveResult.ongoing();
    for (final cell in sessions.active.view.board.cells) {
      last = await whenPlayerActs(PlayerIntent.tap(cell.position));
      if (last.isOver) {
        break;
      }
    }
    return last;
  }

  // Hexa Lines: every offered piece is one red cell on a seven-cell board,
  // so [-1, 0], [0, 0] and [1, 0] make a line.

  /// A Hexa Lines game is open with a piece on [-1, 0].
  Future<void> givenALinesPiecePlaced() async {
    await whenPlayerStarts('hexa-lines');
    await whenPlayerActs(PlayerIntent.drop(0, [-1, 0]));
  }

  /// One cell, [1, 0], is missing from the line.
  Future<void> givenALinesLineOneCellShort() async {
    await givenALinesPiecePlaced();
    await whenPlayerActs(PlayerIntent.drop(1, [0, 0]));
  }

  /// A line was cleared.
  Future<void> givenALinesLineCleared() async {
    await givenALinesLineOneCellShort();
    await whenPlayerCompletesTheLine();
  }

  /// The player cleared a line and left the game.
  Future<void> givenALinesGameLeft() async {
    await givenALinesLineCleared();
    await leaveGame.execute();
  }

  /// The player drops piece 2 on [1, 0], the last cell of the line.
  Future<MoveResult> whenPlayerCompletesTheLine() =>
      whenPlayerActs(PlayerIntent.drop(2, [1, 0]));

  /// A Hexa Lines game that one piece ends is open.
  Future<void> givenALinesGameOnePieceFromTheEnd() async {
    (registry.moduleFor('hexa-lines') as LinesTestModule).forceQuickLoss = true;
    await whenPlayerStarts('hexa-lines');
  }

  /// The game one piece from the end was paused, so saved, and resumed.
  Future<void> givenALinesGameOnePieceFromTheEndSaved() async {
    await givenALinesGameOnePieceFromTheEnd();
    await savedGames.save(sessions.owner, sessions.active.save());
  }

  /// The saved Hexa Lines game ended.
  Future<void> givenALinesGameOver() async {
    await givenALinesGameOnePieceFromTheEndSaved();
    await whenPlayerEndsTheLinesGame();
  }

  /// The player drops the piece that ends the game.
  Future<MoveResult> whenPlayerEndsTheLinesGame() =>
      whenPlayerActs(PlayerIntent.drop(0, [0, 0]));

  // Hexa Merge: a seven-cell board.

  /// A Hexa Merge game is open and one swipe moved its tiles.
  Future<void> givenAMergeSwipeMade() async {
    await whenPlayerStarts('hexa-merge');
    await whenPlayerSwipesUntilTilesMove();
  }

  /// The swipe was undone.
  Future<void> givenAMergeSwipeUndone() async {
    await givenAMergeSwipeMade();
    undoMove.execute();
  }

  /// The game with its swipe undone was paused, so saved, and closed.
  Future<void> givenAMergeGameSavedAndClosed() async {
    await givenAMergeSwipeUndone();
    await pauseGame.execute();
    sessions.close();
  }

  /// The saved Hexa Merge game was continued.
  Future<void> givenAMergeGameResumed() async {
    await givenAMergeGameSavedAndClosed();
    await whenPlayerContinues('hexa-merge');
  }

  /// The player swipes each direction in turn until the tiles move; true
  /// when they did.
  Future<bool> whenPlayerSwipesUntilTilesMove() async {
    for (var direction = 0; direction < 6; direction++) {
      await whenPlayerActs(PlayerIntent.swipe(direction));
      if (sessions.active.view.canUndo) {
        return true;
      }
    }
    return false;
  }

  /// The player swipes each direction in turn until the game ends, and gets
  /// the result of the last swipe.
  Future<MoveResult> whenPlayerSwipesUntilTheGameEnds() async {
    var last = MoveResult.ongoing();
    for (var step = 0; step < 80 && !last.isOver; step++) {
      last = await whenPlayerActs(PlayerIntent.swipe(step % 6));
    }
    return last;
  }

  // Sessions outside the manager.

  /// A Hexa Fit session started straight from its module.
  IPlayableSession fitSession() =>
      registry.moduleFor('hexa-fit').startSession('fit-001', 1);

  /// A Hexa Fit session whose module does not support saving.
  IPlayableSession unsavedFitSession() =>
      FitTestModule(clock, savesGames: false).startSession('fit-001', 1);

  /// A Hexa Merge session whose codec gives an empty payload.
  IPlayableSession mergeSessionWithAnEmptyCodec() {
    final assembled = const GameAssembler().newGame(
      HexaMergeFactory(
        1,
        TestRandomSource(1),
        HexTopology(),
        1,
        const MergeScoringPolicy(),
        SlideMergeRule<NumberTile>(),
      ),
    );
    return GameSession<NumberTile, MergeMove, MergeState>(
      'hexa-merge',
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      const _MergeTestPresenter(),
      EmptyPayloadCodec(),
    );
  }

  /// The kinds of the effects of the last update the screen received.
  Iterable<String> get lastEffectKinds =>
      screenListener.updates.last.effects.map((e) => e.kind);

  /// Asserts that both the screen and app-wide listener received updates.
  void thenBothListenersReceivedUpdates() {
    expect(screenListener.updates, isNotEmpty);
    expect(audioListener.updates.length, screenListener.updates.length);
  }
}

/// In-memory state codec storing live states behind opaque string keys; it
/// refuses a payload it never encoded, as a real codec refuses a payload of
/// an older format (check `saved-game`).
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
      _store[payload] ??
      (throw InvalidValueError('unknown payload "$payload"', 'saved-game'));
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
        Gesture.drop =>
          state.isPlaced(intent.slot)
              ? RelocateFitPiece(intent.slot, Coordinate(intent.cell))
              : PlaceFitPiece(intent.slot, Coordinate(intent.cell)),
        Gesture.rotate => RotateFitPiece(intent.slot, intent.steps),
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
    [
      (
        labelKey: 'statMoves',
        value: '${state.moves}',
        shape: FigureShape.plain,
        total: 0,
        clockLimit: 0,
        noteKey: '',
        noteArgs: const {},
      ),
    ],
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

  @override
  List<List<List<int>>> rowsFilledBy(FitState state, List<List<int>> cells) =>
      const [];
}

class _SortTestPresenter implements IVariantPresenter<SortMove, SortState> {
  const _SortTestPresenter();

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.tap;

  // A tap places the stack of the first slot that holds one.
  @override
  SortMove toMove(PlayerIntent intent, SortState state) =>
      (slot: state.offered.keys.first, at: Coordinate(intent.cell));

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
      (
        labelKey: 'statGoals',
        value: '${state.goals}',
        shape: FigureShape.plain,
        total: 0,
        clockLimit: 0,
        noteKey: '',
        noteArgs: const {},
      ),
      (
        labelKey: 'statMoves',
        value: '${state.moves}',
        shape: FigureShape.plain,
        total: 0,
        clockLimit: 0,
        noteKey: '',
        noteArgs: const {},
      ),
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

  @override
  List<List<List<int>>> rowsFilledBy(SortState state, List<List<int>> cells) =>
      const [];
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
    [
      (
        labelKey: 'statScore',
        value: '${state.score}',
        shape: FigureShape.plain,
        total: 0,
        clockLimit: 0,
        noteKey: '',
        noteArgs: const {},
      ),
    ],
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

  @override
  List<List<List<int>>> rowsFilledBy(LinesState state, List<List<int>> cells) =>
      const [];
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
    [
      (
        labelKey: 'statScore',
        value: '${state.score}',
        shape: FigureShape.plain,
        total: 0,
        clockLimit: 0,
        noteKey: '',
        noteArgs: const {},
      ),
    ],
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

  @override
  List<List<List<int>>> rowsFilledBy(MergeState state, List<List<int>> cells) =>
      const [];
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
    final level = _level(levelDocument);
    final assembled = const GameAssembler().newGame(
      HexaFitFactory(level, _clock),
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
    final level = _level(levelDocument);
    final restored = _codec.decode(saved.payload);
    final assembled = const GameAssembler().resumeGame(
      HexaFitFactory(level, _clock),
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
  int headlineOf(List<GameResult> records) =>
      records.fold(0, (sum, record) => sum + record.stats.stars);

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      FitLevelProgress.outranks(candidate, best);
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
    final factory = HexaSortFactory(
      level,
      TestRandomSource(seed),
      const SortScoringPolicy(),
      const CascadeTransferRule(),
    );
    const c = TileColor.values;
    final source = isLose
        ? FixedPieceSource<ColorStack>([
            // Three trays of three stacks fill the board of 7 cells.
            for (var i = 0; i < 9; i++) ColorStack([c[i % 6]]),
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
      HexaSortFactory(
        level,
        TestRandomSource(0),
        const SortScoringPolicy(),
        const CascadeTransferRule(),
      ),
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
  int headlineOf(List<GameResult> records) =>
      records.fold(0, (sum, record) => sum + record.stats.stars);

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      SortLevelProgress.outranks(candidate, best);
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
    return HexaLinesFactory(
      [piece],
      seed,
      TestRandomSource(seed),
      topology,
      1,
      const LinesScoringPolicy(),
      LineClearRule<TileColor>(),
    );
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
  int headlineOf(List<GameResult> records) => records.first.stats.score;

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

  HexaMergeFactory _factory(int seed) => HexaMergeFactory(
    seed,
    TestRandomSource(seed),
    HexTopology(),
    1,
    const MergeScoringPolicy(),
    SlideMergeRule<NumberTile>(),
  );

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
  int headlineOf(List<GameResult> records) => records.first.stats.score;

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      const HighScoreProgress().isBetter(candidate, best);
}
