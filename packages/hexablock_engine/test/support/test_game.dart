import 'package:hexablock_engine/hexablock_engine.dart';

import 'test_tile.dart';

// A test variant that belongs to no variant of the suite (C-23c): place the
// next piece of a source on an empty cell; full rows clear and score one
// point per cleared cell; the game is won at a target score and lost when
// the board is full or no piece is left. It shows that the engine runs a
// game it knows nothing about.

/// Place the next piece on one cell.
typedef TestMove = ({Coordinate at});

/// What undo brings back of a [TestState]: the board, the score and the
/// source cursor; it leaves out the move count (GoF Memento: memento).
class TestSnapshot {
  TestSnapshot._(this._board, this._score, this._cursor);

  final Board<TestTile> _board;
  final int _score;
  final int _cursor;
}

/// The immutable state of the test variant (GoF Memento: originator).
class TestState implements ISnapshotable<TestState, TestSnapshot> {
  /// A new game on [board] that draws from [source].
  TestState.start(Board<TestTile> board, IPieceSource<TestTile> source)
    : this._(board, source, 0, 0, 0);

  TestState._(
    this._board,
    this._source,
    this._score,
    this._moves,
    this._lastCleared,
  );

  final Board<TestTile> _board;
  final IPieceSource<TestTile> _source;
  final int _score;
  final int _moves;
  final int _lastCleared;

  /// The board.
  Board<TestTile> get board => _board;

  /// The points earned so far.
  int get score => _score;

  /// The moves made, undone ones included.
  int get moves => _moves;

  /// The cells the last move cleared.
  int get lastCleared => _lastCleared;

  /// Whether the source has no piece left.
  bool get hasNoPieceLeft => _source.isExhausted;

  /// This state with the next piece on [at] and one more move.
  TestState placed(Coordinate at) {
    final draw = _source.next();
    return TestState._(
      _board.withCell(at, draw.piece),
      draw.rest,
      _score,
      _moves + 1,
      0,
    );
  }

  /// This state on [board] after the move cleared [cells] cells.
  TestState cleared(Board<TestTile> board, int cells) =>
      TestState._(board, _source, _score, _moves, cells);

  /// This state with [points] more.
  TestState withPointsAdded(int points) =>
      TestState._(_board, _source, _score + points, _moves, _lastCleared);

  @override
  TestSnapshot toSnapshot() => TestSnapshot._(_board, _score, _source.cursor);

  @override
  TestState restoredFrom(TestSnapshot snapshot) => TestState._(
    snapshot._board,
    _source.restoredAt(snapshot._cursor),
    snapshot._score,
    _moves,
    0,
  );
}

/// The event of a move that cleared rows.
class TestRowsCleared extends GameEvent {
  /// The event over the cleared [cells].
  TestRowsCleared(super.cells);

  @override
  String get kind => 'rows-cleared';
}

/// One point per cleared cell.
class TestScoringPolicy implements IScoringPolicy<TestState> {
  @override
  int pointsFor(TestState after) => after.lastCleared;
}

/// Tiles of 2, 4 or 8, drawn from the random source.
class TestRecipe implements IPieceRecipe<TestTile> {
  @override
  Draw<TestTile> draw(IRandomSource random) {
    final draw = random.nextBelow(3);
    return (value: TestTile(2 << draw.value), next: draw.next);
  }
}

/// The rules of the test variant (GoF Strategy).
class TestRules implements IGameRules<TestTile, TestMove, TestState> {
  /// Rules that score with [scoring] and are won at [target] points.
  TestRules(this._scoring, this._target);

  final IScoringPolicy<TestState> _scoring;
  final int _target;
  final LineClearRule<TestTile> _lines = LineClearRule<TestTile>();

  @override
  Board<TestTile> boardOf(TestState state) => state.board;

  @override
  Validation validate(TestState state, TestMove move) =>
      state.board.isEmptyAt(move.at)
      ? (accepted: true, reason: '')
      : (accepted: false, reason: 'test.cell-taken');

  @override
  TestState apply(TestState state, TestMove move) => state.placed(move.at);

  @override
  Resolution<TestState> resolve(TestState state) {
    final rows = _lines.clearFullRows(state.board);
    final settled = state.cleared(rows.board, rows.cleared.length);
    return (
      state: settled.withPointsAdded(_scoring.pointsFor(settled)),
      events: [
        if (rows.lines.isNotEmpty)
          TestRowsCleared(state.board.inFixedOrder(rows.cleared)),
      ],
    );
  }

  @override
  GameEnd evaluate(TestState state) {
    if (state.score >= _target) {
      return GameEnd.won;
    }
    if (state.board.isFull || state.hasNoPieceLeft) {
      return GameEnd.lost;
    }
    return GameEnd.ongoing;
  }

  @override
  GameOutcome outcomeOf(TestState state) => GameOutcome(evaluate(state), {
    'score': state.score,
    'moves': state.moves,
  });
}

/// The factory of the test variant (GoF Abstract Factory), configured with
/// the board, the pieces and the capabilities a test needs.
class TestFactory implements IGameFactory<TestTile, TestMove, TestState> {
  /// A factory of games on a regular board of [radius], won at [target]
  /// points. Without [pieces], the pieces come from [random] seeded with
  /// [seed]. [undo] adds an undo history of [undoLimit] snapshots
  /// (unlimited when absent); [redo] makes it redoable; a [clock] adds a
  /// stopwatch.
  TestFactory({
    required this._radius,
    required this._seed,
    required this._random,
    required this._target,
    required this._pieces,
    required this._undo,
    required this._undoLimit,
    required this._redo,
    required this._clock,
    required this._hidesBoardWhilePaused,
  });

  final int _radius;
  final int _seed;
  final IRandomSource _random;
  final int _target;
  final List<TestTile>? _pieces;
  final bool _undo;
  final int? _undoLimit;
  final bool _redo;
  final IClock? _clock;
  final bool _hidesBoardWhilePaused;

  @override
  Board<TestTile> createBoard() =>
      BoardBuilder<TestTile>(HexTopology()).regular(_radius).build();

  @override
  IGameRules<TestTile, TestMove, TestState> createRules() =>
      TestRules(TestScoringPolicy(), _target);

  @override
  TestState createInitialState(Board<TestTile> board) {
    final pieces = _pieces;
    return TestState.start(
      board,
      pieces == null
          ? SeededPieceSource(_random.seeded(_seed), TestRecipe())
          : FixedPieceSource(pieces),
    );
  }

  @override
  CapabilitySet createCapabilities(
    GameEngine<TestTile, TestMove, TestState> engine,
  ) {
    final redoable = _redo
        ? RedoableSnapshotHistory<TestState, TestSnapshot>(engine, engine.state)
        : null;
    final undoable =
        redoable ??
        (_undo
            ? SnapshotHistory<TestState, TestSnapshot>(
                engine,
                engine.state,
                _undoLimit,
              )
            : null);
    final clock = _clock;
    final timer = clock == null ? null : GameStopwatch<TestState>(clock);
    for (final listener in <IStateListener<TestState>?>[undoable, timer]) {
      if (listener != null) {
        engine.addListener(listener);
      }
    }
    return CapabilitySet(
      undoable: undoable,
      redoable: redoable,
      timer: timer,
      hidesBoardWhilePaused: _hidesBoardWhilePaused,
    );
  }

  @override
  IProgressModel createProgressModel() => const HighScoreProgress();
}
