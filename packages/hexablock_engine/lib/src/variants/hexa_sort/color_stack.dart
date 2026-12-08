import '../../core/board/tile_color.dart';
import '../../core/errors/invalid_value_error.dart';
import 'top_block.dart';

/// A stack of colored tiles, bottom to top: the content of a Hexa Sort cell
/// (FR-50, FR-52, SORT-1).
class ColorStack {
  /// A stack of [tiles], bottom first; refuses an empty stack (check
  /// `stack-empty`).
  ColorStack(List<TileColor> tiles) : _tiles = List.unmodifiable(tiles) {
    if (_tiles.isEmpty) {
      throw InvalidValueError('a stack needs at least one tile', 'stack-empty');
    }
  }

  final List<TileColor> _tiles;

  /// The tiles, bottom first.
  List<TileColor> get tiles => _tiles;

  /// The run of same-color tiles at the top.
  TopBlock get topBlock {
    final color = _tiles.last;
    var size = 0;
    for (var i = _tiles.length - 1; i >= 0 && _tiles[i] == color; i--) {
      size++;
    }
    return TopBlock(color, size);
  }

  /// Whether the whole stack is its top block, so taking it empties the
  /// cell.
  bool get isSingleBlock => topBlock.size == _tiles.length;

  /// This stack with [block] placed on top.
  ColorStack withBlockOnTop(TopBlock block) =>
      ColorStack([..._tiles, for (var i = 0; i < block.size; i++) block.color]);

  /// This stack without its top block. Only for a stack that is not a single
  /// block; the cell of a single block becomes empty instead.
  ColorStack withoutTopBlock() {
    if (isSingleBlock) {
      throw StateError('taking the only block of a stack empties the cell');
    }
    return ColorStack(_tiles.sublist(0, _tiles.length - topBlock.size));
  }

  @override
  String toString() => '[${_tiles.map((c) => c.name).join(', ')}]';
}
