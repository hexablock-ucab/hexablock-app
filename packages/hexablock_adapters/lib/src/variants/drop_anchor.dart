import 'package:hexablock_engine/hexablock_engine.dart';

/// Where to anchor a piece so that its middle cell lands on [tapped].
///
/// A piece is placed by its origin, which is one of its end cells, so a
/// player who taps where the piece should go would see it land shifted. The
/// middle cell is the one with the smallest total distance to all the
/// others, the first in the fixed order of [topology] on a tie; the anchor
/// is [tapped] moved back by that cell, so `cellsAt(anchor)` covers [tapped]
/// with the middle of the piece.
///
/// All geometry comes from [topology] (ADR-0004, C-31): the distance between
/// two cells is the number of steps between neighbors, so the same code
/// finds the middle on hexagons or on square cells.
Coordinate dropAnchor(
  ITopology topology,
  Iterable<Coordinate> cells,
  List<int> tapped,
) {
  final at = Coordinate(tapped);
  final middle = _middleCoordinate(topology, cells);
  if (middle == null) {
    return at;
  }
  final back = Coordinate([
    for (var i = 0; i < middle.dimension; i++) -middle.component(i),
  ]);
  return topology.translate(at, back);
}

/// The cell of [pieceCells] that [dropAnchor] places over the target cell on
/// [topology] (ADR-0004, C-31).
List<int> dropMiddleCell(ITopology topology, List<List<int>> pieceCells) {
  final middle = _middleCoordinate(topology, [
    for (final cell in pieceCells) Coordinate(cell),
  ]);
  if (middle == null) {
    return const [0, 0];
  }
  return List<int>.unmodifiable([
    for (var i = 0; i < middle.dimension; i++) middle.component(i),
  ]);
}

/// The board cells covered when a piece with [pieceCells] is dropped onto
/// [targetCell] on [topology] (ADR-0004, C-31).
List<List<int>> dropFootprint(
  ITopology topology,
  List<List<int>> pieceCells,
  List<int> targetCell,
) {
  if (pieceCells.isEmpty) {
    return const [];
  }
  final coordinates = [for (final cell in pieceCells) Coordinate(cell)];
  final anchor = dropAnchor(topology, coordinates, targetCell);
  return [
    for (final offset in topology.inFixedOrder(coordinates))
      _components(topology.translate(anchor, offset)),
  ];
}

Coordinate? _middleCoordinate(ITopology topology, Iterable<Coordinate> cells) {
  final shape = topology.inFixedOrder(cells);
  if (shape.isEmpty) {
    return null;
  }
  var middle = shape.first;
  var best = -1;
  for (final cell in shape) {
    final total = _totalDistance(topology, cell, shape);
    if (best < 0 || total < best) {
      best = total;
      middle = cell;
    }
  }
  return middle;
}

List<int> _components(Coordinate at) => List<int>.unmodifiable([
  for (var i = 0; i < at.dimension; i++) at.component(i),
]);

/// The sum of the steps from [from] to every cell of [shape], by a
/// breadth-first search over the neighbors of [topology].
///
/// A connected piece of n cells joins any two of them in at most n - 1
/// steps, so the search stops there; a cell it does not reach counts n
/// steps, which keeps the search finite on any topology.
int _totalDistance(
  ITopology topology,
  Coordinate from,
  List<Coordinate> shape,
) {
  // Adapted from: Red Blob Games, "Introduction to the A* Algorithm",
  // breadth-first search, https://www.redblobgames.com/pathfinding/a-star/introduction.html
  final limit = shape.length - 1;
  final steps = <Coordinate, int>{from: 0};
  var frontier = [from];
  for (var depth = 1; depth <= limit && frontier.isNotEmpty; depth++) {
    final next = <Coordinate>[];
    for (final cell in frontier) {
      for (final neighbor in topology.neighborsOf(cell)) {
        if (!steps.containsKey(neighbor)) {
          steps[neighbor] = depth;
          next.add(neighbor);
        }
      }
    }
    frontier = next;
  }
  var total = 0;
  for (final cell in shape) {
    total += steps[cell] ?? shape.length;
  }
  return total;
}
