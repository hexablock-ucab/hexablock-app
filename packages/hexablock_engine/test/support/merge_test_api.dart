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

/// Testing API for one swipe in each of the six hex directions (FR-61).
///
/// Holds one radius-1 game per direction, each with two equal tiles lined up
/// toward the edge of its direction, so a test swipes them all in one Act.
class MergeDirectionsTestApi {
  MergeDirectionsTestApi._(this._games);

  /// Six games, one per direction `0 .. 5`, each with two 2s on the line that
  /// ends at the edge cell of that direction.
  factory MergeDirectionsTestApi.givenTwoEqualTilesLinedUpTowardEachEdge() =>
      MergeDirectionsTestApi._([
        for (final (direction, occupied, edge) in _pairsTowardEachEdge)
          (
            direction: direction,
            edge: edge,
            game: MergeTestApi.onBoard(
              radius: 1,
              occupied: occupied,
              spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
            ),
          ),
      ]);

  // Direction, the two equal tiles, and the edge cell they slide against.
  static const _pairsTowardEachEdge = <(int, Map<(int, int), int>, (int, int))>[
    (0, {(-1, 0): 2, (0, 0): 2}, (1, 0)),
    (1, {(-1, 1): 2, (0, 0): 2}, (1, -1)),
    (2, {(0, 1): 2, (0, 0): 2}, (0, -1)),
    (3, {(1, 0): 2, (0, 0): 2}, (-1, 0)),
    (4, {(1, -1): 2, (0, 0): 2}, (-1, 1)),
    (5, {(0, -1): 2, (0, 0): 2}, (0, 1)),
  ];

  final List<({int direction, (int, int) edge, MergeTestApi game})> _games;

  /// Swipes each game toward its own edge; answers whether each was accepted.
  List<bool> whenSwipingEachGameTowardItsEdge() => [
    for (final entry in _games) entry.game.whenSwiping(entry.direction),
  ];

  /// The tile value on the edge cell of each game, in direction order.
  List<int?> get thenValuesAtTheEdges => [
    for (final entry in _games)
      entry.game.thenValueAt(entry.edge.$1, entry.edge.$2),
  ];
}
