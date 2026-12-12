import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/geometry/shape.dart';

/// A piece of a Hexa Fit level (FR-40, FIT-2).
///
/// An entity: it compares by its id, so two equal shapes are two pieces.
/// It turns itself and says which cells it covers. The level keeps the ids
/// unique.
class FitPiece {
  /// Creates the piece [id] with its outline [shape]; refuses a negative id
  /// (check `piece-id`).
  FitPiece(int id, Shape shape) : _id = id, _shape = shape {
    if (id < 0) {
      throw InvalidValueError('piece id $id is below 0', 'piece-id');
    }
  }

  final int _id;
  final Shape _shape;

  /// The identity of the piece in its level.
  int get id => _id;

  /// Its number of cells.
  int get size => _shape.size;

  /// Its outline in its current orientation, relative to the point it turns
  /// around.
  Set<Coordinate> get cells => _shape.cells;

  /// The same piece turned by [steps] of its topology (FIT-2, FIT-7).
  FitPiece rotated(int steps) => FitPiece(_id, _shape.rotated(steps));

  /// The cells it covers with its origin at [anchor].
  Set<Coordinate> cellsAt(Coordinate anchor) => _shape.placedAt(anchor);

  @override
  bool operator ==(Object other) => other is FitPiece && other._id == _id;

  @override
  int get hashCode => _id.hashCode;
}
