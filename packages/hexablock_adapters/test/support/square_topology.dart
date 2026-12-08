import 'package:hexablock_engine/hexablock_engine.dart';

/// A test double of square cells on `[x, y]` with four neighbors, so a test
/// can prove that code follows the topology it receives and not hexagons.
/// Only the operations the adapters call are implemented.
class SquareTopology implements ITopology {
  /// Creates the topology.
  SquareTopology();

  static final List<List<int>> _directions = [
    [1, 0],
    [0, -1],
    [-1, 0],
    [0, 1],
  ];

  @override
  String get id => 'square';

  @override
  int get directionCount => _directions.length;

  @override
  int get axisCount => 2;

  @override
  bool isValid(Coordinate at) => at.dimension == 2;

  @override
  List<Coordinate> neighborsOf(Coordinate at) => [
    for (final d in _directions)
      Coordinate([at.component(0) + d[0], at.component(1) + d[1]]),
  ];

  @override
  Coordinate translate(Coordinate cell, Coordinate by) => Coordinate([
    cell.component(0) + by.component(0),
    cell.component(1) + by.component(1),
  ]);

  @override
  List<Coordinate> inFixedOrder(Iterable<Coordinate> cells) =>
      cells.toList()..sort((a, b) {
        final byY = a.component(1).compareTo(b.component(1));
        return byY != 0 ? byY : a.component(0).compareTo(b.component(0));
      });

  @override
  Coordinate step(Coordinate from, int towards) => neighborsOf(from)[towards];

  @override
  Coordinate rotate(Coordinate cell, int steps) => throw UnimplementedError();

  @override
  List<List<Coordinate>> rowsAlong(int axis, Set<Coordinate> cells) =>
      throw UnimplementedError();

  @override
  List<Coordinate> orderedTowards(int towards, Iterable<Coordinate> cells) =>
      throw UnimplementedError();

  @override
  Set<Coordinate> regularShape(int radius) => throw UnimplementedError();
}
