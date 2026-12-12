import '../../core/board/board.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/memento/snapshotable.dart';
import '../../core/pieces/piece_source.dart';
import 'number_tile.dart';
import 'tile_spawn.dart';

part 'merge_snapshot.dart';

/// Swipe every tile on the board toward [direction] (FR-61).
typedef MergeMove = ({int direction});

/// The state after a tile spawned, and the cell where it landed.
typedef SpawnedState = ({MergeState state, Coordinate at});

/// The whole immutable state of a Hexa Merge game (GoF Memento: originator;
/// FR-60 to FR-67, FR-16, MERGE-1 to MERGE-4, SCORE-2).
///
/// [start] spawns two initial tiles on an empty board. Each transition returns
/// a new state while preserving invariants. Undo restores the board, score,
/// [IPieceSource] cursor and [targetReached] flag through [MergeSnapshot].
class MergeState implements ISnapshotable<MergeState, MergeSnapshot> {
  /// Builds or restores a state from every field; refuses negative `score`
  /// (check `merge-score`).
  MergeState(
    Board<NumberTile> board,
    int score,
    IPieceSource<TileSpawn> source,
    NumberTile target,
    bool targetReached,
    Map<Coordinate, NumberTile> mergedLastMove, [
    Map<Coordinate, Coordinate> slidLastMove = const {},
  ]) : _board = board,
       _score = score,
       _source = source,
       _target = target,
       _targetReached = targetReached,
       _mergedLastMove = Map.unmodifiable(mergedLastMove),
       _slidLastMove = Map.unmodifiable(slidLastMove) {
    if (score < 0) {
      throw InvalidValueError('score $score is below 0', 'merge-score');
    }
  }

  /// Default goal tile of Hexa Merge (FR-64).
  static final NumberTile defaultTarget = NumberTile(2048);

  /// A new game on [board], spawning two initial tiles from [source]
  /// (FR-60, FR-63).
  static MergeState start(
    Board<NumberTile> board,
    IPieceSource<TileSpawn> source, {
    NumberTile? target,
  }) {
    final first = _spawnOn(board, source);
    final second = _spawnOn(first.board, first.source);
    return MergeState(
      second.board,
      0,
      second.source,
      target ?? defaultTarget,
      false,
      const {},
    );
  }

  final Board<NumberTile> _board;
  final int _score;
  final IPieceSource<TileSpawn> _source;
  final NumberTile _target;
  final bool _targetReached;
  final Map<Coordinate, NumberTile> _mergedLastMove;
  final Map<Coordinate, Coordinate> _slidLastMove;

  /// The board of numbered tiles.
  Board<NumberTile> get board => _board;

  /// The total score so far (FR-65, SCORE-2).
  int get score => _score;

  /// The goal tile of this game (FR-64).
  NumberTile get target => _target;

  /// Whether the target tile has already been reached (FR-64).
  bool get targetReached => _targetReached;

  /// The tiles produced by merges on the last swipe, keyed by coordinate.
  Map<Coordinate, NumberTile> get mergedLastMove => _mergedLastMove;

  /// Where each tile that moved on the last swipe went, keyed by the cell
  /// it left.
  Map<Coordinate, Coordinate> get slidLastMove => _slidLastMove;

  /// The coordinates of tiles produced on the last move that reached [target].
  List<Coordinate> get targetReachedCellsLastMove => [
    for (final entry in _mergedLastMove.entries)
      if (entry.value.reaches(_target)) entry.key,
  ];

  /// The generator cursor of the spawn source, for saving the game (FR-16).
  int get sourceCursor => _source.cursor;

  /// The state after a swipe produced [board] and [merged] tiles, moving
  /// the tiles as [slid] says.
  MergeState withSlideApplied(
    Board<NumberTile> board,
    Map<Coordinate, NumberTile> merged, [
    Map<Coordinate, Coordinate> slid = const {},
  ]) => MergeState(board, _score, _source, _target, _targetReached, merged, {
    for (final MapEntry(key: from, value: to) in slid.entries)
      if (from != to) from: to,
  });

  /// The state with [points] added to the score (FR-65).
  MergeState withPointsAdded(int points) => MergeState(
    _board,
    _score + points,
    _source,
    _target,
    _targetReached,
    _mergedLastMove,
    _slidLastMove,
  );

  /// The state recording that the target tile was reached (FR-64).
  MergeState withTargetReached() => MergeState(
    _board,
    _score,
    _source,
    _target,
    true,
    _mergedLastMove,
    _slidLastMove,
  );

  /// The state with one new tile spawned on an empty cell, together with the
  /// coordinate where it appeared (FR-63).
  SpawnedState withTileSpawned() {
    final spawned = _spawnOn(_board, _source);
    return (
      state: MergeState(
        spawned.board,
        _score,
        spawned.source,
        _target,
        _targetReached,
        _mergedLastMove,
        _slidLastMove,
      ),
      at: spawned.at,
    );
  }

  @override
  MergeSnapshot toSnapshot() =>
      MergeSnapshot._(_board, _score, _source.cursor, _targetReached);

  @override
  MergeState restoredFrom(MergeSnapshot snapshot) => MergeState(
    snapshot._board,
    snapshot._score,
    _source.restoredAt(snapshot._sourceCursor),
    _target,
    snapshot._targetReached,
    const {},
  );

  static ({
    Board<NumberTile> board,
    IPieceSource<TileSpawn> source,
    Coordinate at,
  })
  _spawnOn(Board<NumberTile> board, IPieceSource<TileSpawn> source) {
    final draw = source.next();
    final at = draw.piece.selectCell(board.emptyCoordinates);
    return (
      board: board.withCell(at, draw.piece.tile),
      source: draw.rest,
      at: at,
    );
  }
}
