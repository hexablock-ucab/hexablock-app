import '../errors/invalid_value_error.dart';
import 'coordinate.dart';
import 'topology.dart';

/// A set of cells relative to the origin: a piece outline or a Fit figure
/// (FR-31, FR-40, FIT-2, LINES-5, FIT-1).
///
/// It moves and rotates through its topology, so it works on any grid.
class Shape {
  /// Creates a shape: at least one cell (check `shape-empty`), every cell
  /// valid in [topology] (check `shape-cell`), all connected through
  /// neighbors (check `shape-disconnected`).
  Shape(Set<Coordinate> cells, ITopology topology)
    : _cells = Set.unmodifiable(cells),
      _topology = topology {
    if (_cells.isEmpty) {
      throw InvalidValueError('a shape needs at least one cell', 'shape-empty');
    }
    for (final cell in _cells) {
      if (!_topology.isValid(cell)) {
        throw InvalidValueError(
          '$cell is not valid in "${_topology.id}"',
          'shape-cell',
        );
      }
    }
    if (!_isConnected()) {
      throw InvalidValueError(
        'the cells of a shape must touch through neighbors',
        'shape-disconnected',
      );
    }
  }

  final Set<Coordinate> _cells;
  final ITopology _topology;

  /// The cells, relative to the origin.
  Set<Coordinate> get cells => _cells;

  /// The number of cells.
  int get size => _cells.length;

  /// The cells moved so that the origin lands on [anchor].
  Set<Coordinate> placedAt(Coordinate anchor) => {
    for (final cell in _cells) _topology.translate(cell, anchor),
  };

  /// This shape turned [steps] steps around the origin.
  Shape rotated(int steps) => Shape({
    for (final cell in _cells) _topology.rotate(cell, steps),
  }, _topology);

  /// Whether the shape encloses cells that are not in it, on the unbounded
  /// grid (FIT-1: a figure has none).
  ///
  /// A region a few rings wider than the shape stands for the unbounded
  /// grid: an outside cell that cannot reach the region's border without
  /// crossing the shape is enclosed.
  bool get hasHoles {
    var region = Set.of(_cells);
    for (var ring = 0; ring <= size; ring++) {
      region = {
        ...region,
        for (final cell in region) ..._topology.neighborsOf(cell),
      };
    }
    final outside = region.difference(_cells);
    final reached = {
      for (final cell in outside)
        if (_topology.neighborsOf(cell).any((n) => !region.contains(n))) cell,
    };
    final pending = reached.toList();
    while (pending.isNotEmpty) {
      for (final next in _topology.neighborsOf(pending.removeLast())) {
        if (outside.contains(next) && reached.add(next)) {
          pending.add(next);
        }
      }
    }
    return reached.length != outside.length;
  }

  bool _isConnected() {
    final reached = <Coordinate>{_cells.first};
    final pending = <Coordinate>[_cells.first];
    while (pending.isNotEmpty) {
      for (final next in _topology.neighborsOf(pending.removeLast())) {
        if (_cells.contains(next) && reached.add(next)) {
          pending.add(next);
        }
      }
    }
    return reached.length == _cells.length;
  }
}
