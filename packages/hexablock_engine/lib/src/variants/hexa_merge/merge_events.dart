import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';

/// Tiles slid on a swipe (FR-61, MERGE-2): the cells come in pairs, the
/// cell a tile left and the cell it reached, and the amount is the number
/// of tiles that moved.
class TilesSlid extends GameEvent {
  /// The event of the tiles that moved, keyed by the cell they left.
  TilesSlid(Map<Coordinate, Coordinate> moves)
    : super([
        for (final MapEntry(key: from, value: to) in moves.entries) ...[
          from,
          to,
        ],
      ], amount: moves.length);

  @override
  String get kind => kindName;

  /// The [kind] of every event of this class.
  static const String kindName = 'tiles-slid';
}

/// One or more pairs of equal tiles merged on a swipe (FR-62, FR-09, MERGE-2).
class TilesMerged extends GameEvent {
  /// The event of merging tiles into [cells].
  TilesMerged(Iterable<Coordinate> cells) : super(List.unmodifiable(cells));

  @override
  String get kind => 'tiles-merged';
}

/// A new tile spawned on an empty cell after a valid swipe (FR-63, FR-09).
class TileSpawned extends GameEvent {
  /// The event of spawning a tile at [at].
  TileSpawned(Coordinate at) : super([at]);

  @override
  String get kind => 'tile-spawned';
}

/// The target tile (`2048`) was formed for the first time (FR-64, FR-09).
class TargetReached extends GameEvent {
  /// The event of reaching the target tile at [cells].
  TargetReached(Iterable<Coordinate> cells) : super(List.unmodifiable(cells));

  @override
  String get kind => kindName;

  /// The [kind] of every event of this class.
  static const String kindName = 'target-reached';
}
