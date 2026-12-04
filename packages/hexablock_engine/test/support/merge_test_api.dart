import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_mother.dart';
import 'merge_mother.dart';
import 'recording_listener.dart';

/// Testing API for Hexa Merge (AGENTS.md §5).
///
/// Wraps the assembled [HexaMergeEngine], its capabilities, its progress model
/// and a state listener behind `given...`, `when...` and `then...` operations
/// so each test tells one game story with a single Act.
class MergeTestApi {
  MergeTestApi._(this._factory, this._assembled) {
    _assembled.engine.addListener(_listener);
  }

  /// Starts a new game through [GameAssembler.newGame] and [HexaMergeFactory].
  factory MergeTestApi.newGame({
    int seed = 7,
    int radius = 2,
    int? target,
    int fourPerHundred = 10,
  }) {
    final factory = MergeMother.factory(
      seed: seed,
      radius: radius,
      target: target,
      fourPerHundred: fourPerHundred,
    );
    return MergeTestApi._(factory, const GameAssembler().newGame(factory));
  }

  /// Starts a game from an exact board arrangement and spawn sequence via
  /// [GameAssembler.resumeGame] so rule tests control every tile and spawn.
  factory MergeTestApi.onBoard({
    int radius = 2,
    Map<(int, int), int> occupied = const {},
    List<TileSpawn>? spawns,
    int seed = 7,
    int score = 0,
    int target = 2048,
    bool targetReached = false,
  }) {
    final factory = MergeMother.factory(
      seed: seed,
      radius: radius,
      target: target,
    );
    final source = spawns != null
        ? MergeMother.fixedSource(spawns)
        : MergeMother.seededSource(seed: seed);
    final initial = MergeMother.rawState(
      onBoard: MergeMother.board(radius: radius, occupied: occupied),
      score: score,
      source: source,
      target: target,
      targetReached: targetReached,
    );
    return MergeTestApi._(
      factory,
      const GameAssembler().resumeGame(factory, initial),
    );
  }

  final HexaMergeFactory _factory;
  final AssembledGame<NumberTile, MergeMove, MergeState> _assembled;
  final RecordingListener<MergeState> _listener = RecordingListener();

  HexaMergeEngine get _engine => _assembled.engine;

  // Given.

  /// Plays a sequence of swipe directions in Arrange.
  MergeTestApi givenSwipesPlayed(List<int> directions) {
    for (final direction in directions) {
      _engine.submit((direction: direction));
    }
    return this;
  }

  /// Undoes once in Arrange.
  MergeTestApi givenUndoneOnce() {
    _assembled.capabilities.undo();
    return this;
  }

  /// Rebuilds the game in a new session from the current state and saved
  /// `sourceCursor` (FR-16).
  MergeTestApi givenResumedFromCursor({int seed = 7}) {
    final current = _engine.state;
    final restoredSource = MergeMother.seededSource(seed: seed)
        .restoredAt(current.sourceCursor);
    final state = MergeMother.rawState(
      onBoard: current.board,
      score: current.score,
      source: restoredSource,
      target: current.target.value,
      targetReached: current.targetReached,
    );
    return MergeTestApi._(
      _factory,
      const GameAssembler().resumeGame(_factory, state),
    );
  }

  // When.

  /// Swipes in [direction]; answers whether the move was accepted.
  bool whenSwiping(int direction) => _engine.submit((direction: direction));

  /// Plays a sequence of swipe directions as one story Act.
  void whenSwipingSequence(List<int> directions) =>
      givenSwipesPlayed(directions);

  /// Asks the game's capabilities to undo; answers whether restored.
  bool whenUndoing() => _assembled.capabilities.undo();

  // Then.

  /// The current phase.
  PhaseKind get thenPhase => _engine.phase;

  /// Total cell count of the board.
  int get thenBoardSize => _engine.board.coordinates.length;

  /// Occupied cells mapped to their tiles.
  Map<Coordinate, NumberTile> get thenOccupied => _engine.board.occupied;

  /// Tile value at `[q, r]`, or null when empty.
  int? thenValueAt(int q, int r) =>
      _engine.board.occupied[BoardMother.at(q, r)]?.value;

  /// Current score.
  int get thenScore => _engine.state.score;

  /// Whether the target tile has been reached.
  bool get thenTargetReached => _engine.state.targetReached;

  /// Current source cursor.
  int get thenSourceCursor => _engine.state.sourceCursor;

  /// Events emitted on the last change.
  List<GameEvent> get thenLastEvents => _listener.changes.last.events;

  /// Event kinds emitted on the last change.
  List<String> get thenLastEventKinds => [
    for (final event in thenLastEvents) event.kind,
  ];

  /// Rejection key of the last change.
  String get thenRejection => _listener.changes.last.rejection;

  /// Current outcome reported by the engine.
  GameOutcome get thenOutcome => _engine.outcome;

  /// Capabilities of the assembled game.
  CapabilitySet get thenCapabilities => _assembled.capabilities;

  /// Progress model of the assembled game.
  IProgressModel get thenProgressModel => _assembled.progressModel;
}
