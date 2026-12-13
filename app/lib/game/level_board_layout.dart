import 'dart:math' as math;
import 'dart:ui';

/// Where each level sits on the board of the level select (spec §6.7): rows of
/// three in a zigzag, or rows of two and three when they close exactly. The
/// board grows downwards past the stage, so any number of levels fits (FR-14).
class LevelBoardLayout {
  /// The board of [count] levels on a stage of [width] × [height], seen with
  /// [squash]; [headroom] is how far, in radii, a tile rises above its cell.
  LevelBoardLayout(
    int count, {
    required double width,
    required double height,
    required double squash,
    double headroom = .12,
  }) : rows = _rowsOf(count) {
    final zigzag = !_alternates(rows);
    final span = zigzag ? 2.5 : (rows.fold(0, math.max) - 1).toDouble();
    final tall = (rows.length - 1) * 1.5 * squash + 2.14 * squash + headroom;
    radius = math.max(
      _smallest,
      math.min(
        _largest,
        math.min(
          (width - 32) / ((span + 1.07) * math.sqrt(3)),
          (height - 22) / tall,
        ),
      ),
    );
    cellWidth = radius * math.sqrt(3);
    final used = radius * tall + 22;
    final top =
        math.max(0.0, (height - used) / 2) +
        (headroom + 1.07 * squash) * radius +
        6;
    centres = [
      for (final (j, row) in rows.indexed)
        for (var i = 0; i < row; i++)
          Offset(
            width / 2 +
                (zigzag ? i - 1 + (j.isOdd ? .25 : -.25) : i - (row - 1) / 2) *
                    cellWidth,
            top + j * 1.5 * radius * squash,
          ),
    ];
    size = Size(width, math.max(height, used));
  }

  static const double _smallest = 40;
  static const double _largest = 56;

  /// How many levels each row holds, top to bottom.
  final List<int> rows;

  /// The radius of a cell.
  late final double radius;

  /// The distance between two neighbors of a row.
  late final double cellWidth;

  /// The centre of each level's cell, in level order.
  late final List<Offset> centres;

  /// The size of the board, at least that of the stage.
  late final Size size;

  static bool _alternates(List<int> rows) =>
      rows.contains(2) &&
      rows.length > 1 &&
      [for (var i = 1; i < rows.length; i++) rows[i] + rows[i - 1]]
          .every((pair) => pair == 5);

  static List<int> _rowsOf(int count) {
    if (count % 3 != 0) {
      for (final (first, second) in [(2, 3), (3, 2)]) {
        final rows = <int>[];
        var total = 0;
        while (total < count) {
          rows.add(rows.length.isEven ? first : second);
          total += rows.last;
        }
        if (total == count) {
          return rows;
        }
      }
    }
    return [for (var left = count; left > 0; left -= 3) math.min(3, left)];
  }
}
