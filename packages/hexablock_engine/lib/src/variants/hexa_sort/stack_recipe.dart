part of 'sort_level.dart';

/// Draws one stack of the tray (SORT-8): a size uniform in
/// `[minSize, maxSize]`, then each tile's color uniform among the colors,
/// bottom tile first.
///
/// Only [SortLevel.trayFrom] creates it, after the level checked its colors
/// and sizes (S1), so the rule lives in one place.
class StackRecipe implements IPieceRecipe<ColorStack> {
  StackRecipe._(List<TileColor> colors, int minSize, int maxSize)
    : _colors = colors,
      _minSize = minSize,
      _maxSize = maxSize;

  final List<TileColor> _colors;
  final int _minSize;
  final int _maxSize;

  @override
  Draw<ColorStack> draw(IRandomSource random) {
    final size = random.nextBelow(_maxSize - _minSize + 1);
    var next = size.next;
    final tiles = <TileColor>[];
    for (var i = 0; i < _minSize + size.value; i++) {
      final color = next.nextBelow(_colors.length);
      tiles.add(_colors[color.value]);
      next = color.next;
    }
    return (value: ColorStack(tiles), next: next);
  }
}
