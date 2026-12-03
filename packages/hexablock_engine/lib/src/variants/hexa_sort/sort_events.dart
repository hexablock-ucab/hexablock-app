import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';

/// A top block moved from one stack to a neighbor (FR-52, SORT-1); the cells
/// are `[from, to]`. The StackMerged event of assignment §3.3.
class StackTransferred extends GameEvent {
  /// The block moved from [from] onto [to].
  StackTransferred(Coordinate from, Coordinate to) : super([from, to]);

  @override
  String get kind => 'stack-transferred';
}

/// A block of 10 or more tiles left the board (FR-53, SORT-4); the cell is
/// `[at]`.
class BlockRemoved extends GameEvent {
  /// The block on top of [at] was removed.
  BlockRemoved(Coordinate at) : super([at]);

  @override
  String get kind => 'block-removed';
}
