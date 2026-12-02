import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/shape.dart';

/// A piece of a Hexa Fit level (FIT-2).
///
/// It compares by [id]: two equal shapes are two pieces with their own
/// identity. The level keeps the ids unique.
class FitPiece {
  /// Creates a piece; [id] is its position in the level, from 0.
  FitPiece({required this.id, required this.shape}) {
    if (id < 0) {
      throw InvalidValueError('piece id $id is below 0');
    }
  }

  /// The identity of the piece in its level.
  final int id;

  /// The outline of the piece, relative to the point it turns around.
  final Shape shape;

  @override
  bool operator ==(Object other) => other is FitPiece && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
