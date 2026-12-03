import '../../core/board/tile_color.dart';
import '../../core/errors/invalid_value_error.dart';

/// The run of same-color tiles at the top of a stack: the unit of transfer
/// (SORT-1, SORT-4, FR-53).
class TopBlock {
  /// A block of [size] tiles of [color]; refuses a size below 1 (check
  /// `block-size`).
  TopBlock(TileColor color, int size) : _color = color, _size = size {
    if (size < 1) {
      throw InvalidValueError('a block of $size tiles is empty', 'block-size');
    }
  }

  static const int _removalSize = 10;

  final TileColor _color;
  final int _size;

  /// The color of every tile of the block.
  TileColor get color => _color;

  /// Its number of tiles.
  int get size => _size;

  /// Whether the block is removed at once (SORT-4).
  bool get reachesRemoval => _size >= _removalSize;

  /// This block with [other] on top; both must have the same color (check
  /// `block-color`).
  TopBlock joinedWith(TopBlock other) {
    if (other._color != _color) {
      throw InvalidValueError(
        'a ${other._color.name} block cannot join a ${_color.name} block',
        'block-color',
      );
    }
    return TopBlock(_color, _size + other._size);
  }
}
