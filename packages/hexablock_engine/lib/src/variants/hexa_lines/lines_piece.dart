import '../../core/board/tile_color.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/geometry/shape.dart';

/// A poly-hex of 1 to 5 cells with its color (FR-31, LINES-4, LINES-5,
/// LINES-7).
///
/// It never rotates or mirrors: each orientation the catalog offers is its
/// own entry.
class LinesPiece {
  /// Creates a piece of [shape] and [color]; refuses a shape outside 1 to 5
  /// cells (check `lines-piece-size`).
  LinesPiece(Shape shape, TileColor color) : _shape = shape, _color = color {
    if (shape.size < 1 || shape.size > _maxCells) {
      throw InvalidValueError(
        'a Hexa Lines piece has 1 to $_maxCells cells, not ${shape.size}',
        'lines-piece-size',
      );
    }
  }

  static const int _maxCells = 5;

  final Shape _shape;
  final TileColor _color;

  /// The color placed on every cell of the piece (LINES-7).
  TileColor get color => _color;

  /// Its outline relative to the origin, for the presenter.
  Set<Coordinate> get cells => _shape.cells;

  /// Its number of cells, counted when placed (LINES-3).
  int get size => _shape.size;

  /// The cells it covers with its origin at [anchor].
  Set<Coordinate> cellsAt(Coordinate anchor) => _shape.placedAt(anchor);
}
