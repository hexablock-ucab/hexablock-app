import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';

/// A top block moved from one stack to a neighbor (FR-52, SORT-1); the cells
/// are `[from, to]` and the amount is the tiles of the block. The StackMerged
/// event of assignment §3.3.
class StackTransferred extends GameEvent {
  /// The block of [tiles] tiles moved from [from] onto [to].
  StackTransferred(Coordinate from, Coordinate to, int tiles)
    : super([from, to], amount: tiles);

  @override
  String get kind => kindName;

  /// The [kind] of every event of this class.
  static const String kindName = 'stack-transferred';
}

/// A block of 10 or more tiles left the board (FR-53, SORT-4); the cell is
/// `[at]` and the amount is the tiles of the block.
class BlockRemoved extends GameEvent {
  /// The block of [tiles] tiles on top of [at] was removed.
  BlockRemoved(Coordinate at, int tiles) : super([at], amount: tiles);

  @override
  String get kind => 'block-removed';
}
