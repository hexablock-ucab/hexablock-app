import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';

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
  String get kind => 'target-reached';
}
