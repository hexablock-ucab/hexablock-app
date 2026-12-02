import '../errors/invalid_value_error.dart';
import 'coordinate.dart';
import 'topology.dart';

/// A set of cells relative to the origin: a piece outline.
///
/// It has at least one cell, every cell is valid in its topology and the
/// cells are connected through neighbors.
class Shape {
  /// Creates a shape and checks its invariant.
  Shape(Set<Coordinate> cells, this.topology)
    : cells = Set.unmodifiable(cells) {
    if (cells.isEmpty) {
      throw const InvalidValueError('a shape needs at least one cell');
    }
    for (final cell in cells) {
      if (!topology.isValid(cell)) {
        throw InvalidValueError('$cell is not valid in "${topology.id}"', 'L2');
      }
    }
    if (!isConnected(cells, topology)) {
      throw const InvalidValueError('the cells of a shape must be connected');
    }
  }

  /// The cells, relative to the origin of [topology].
  final Set<Coordinate> cells;

  /// The topology the cells belong to.
  final ITopology topology;

  /// The number of cells.
  int get size => cells.length;

  /// The cells moved so that the origin lands on [anchor].
  Set<Coordinate> placedAt(Coordinate anchor) => {
    for (final cell in cells) topology.translate(cell, anchor),
  };

  /// This shape turned [steps] steps around the origin.
  Shape rotated(int steps) =>
      Shape({for (final cell in cells) topology.rotate(cell, steps)}, topology);

  /// Whether [cells] form one group through neighbors of [topology].
  static bool isConnected(Set<Coordinate> cells, ITopology topology) {
    if (cells.isEmpty) {
      return false;
    }
    final reached = <Coordinate>{cells.first};
    final pending = <Coordinate>[cells.first];
    while (pending.isNotEmpty) {
      for (final next in topology.neighborsOf(pending.removeLast())) {
        if (cells.contains(next) && reached.add(next)) {
          pending.add(next);
        }
      }
    }
    return reached.length == cells.length;
  }
}
