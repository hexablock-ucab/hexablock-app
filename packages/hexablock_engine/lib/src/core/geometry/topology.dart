import 'coordinate.dart';

/// The grid geometry (Strategy, ADR-0004, C-31, NFR-02).
///
/// The board, the rules and the shapes depend on it, never on hexagons, so a
/// board of another shape needs a new topology and no change in the engine.
/// Directions are `0 .. directionCount - 1`, axes `0 .. axisCount - 1`.
/// [id] is the name a level file gives in `board.topology`.
abstract interface class ITopology {
  /// The name of the topology in a level file (`"hex"`).
  String get id;

  /// How many directions lead from a cell to a neighbor.
  int get directionCount;

  /// How many axes draw straight rows of cells (game-rules Terms).
  int get axisCount;

  /// Whether [at] is a position of this topology.
  bool isValid(Coordinate at);

  /// The cells that share an edge with [at].
  List<Coordinate> neighborsOf(Coordinate at);

  /// The neighbor of [from] in direction [towards].
  Coordinate step(Coordinate from, int towards);

  /// [cell] moved by the offset [by].
  Coordinate translate(Coordinate cell, Coordinate by);

  /// [cell] turned [steps] steps around the origin; negative steps turn back.
  Coordinate rotate(Coordinate cell, int steps);

  /// The maximal straight runs of [cells] along [axis], each run in the
  /// order of the axis, the runs in the fixed order of their first cell.
  List<List<Coordinate>> rowsAlong(int axis, Set<Coordinate> cells);

  /// [cells] in the fixed order of this topology (game-rules Terms).
  List<Coordinate> inFixedOrder(Iterable<Coordinate> cells);

  /// [cells] with the ones nearest the edge in direction [towards] first,
  /// the order in which a slide moves them.
  List<Coordinate> orderedTowards(int towards, Iterable<Coordinate> cells);

  /// The regular region of [radius] around the origin; empty below 0.
  Set<Coordinate> regularShape(int radius);
}
