import 'coordinate.dart';

/// The grid geometry (Strategy, ADR-0004).
///
/// Boards, rules and shapes depend on it, never on hexagons. [id] is the name
/// a level file gives in `board.topology`.
///
/// Task 0007 adds the members that reading a level needs; the engine task (E2)
/// adds the directions, the axes and the orders the rules use.
abstract interface class ITopology {
  /// The name of the topology in a level file (`"hex"`).
  String get id;

  /// The cell every piece turns around.
  Coordinate get origin;

  /// Whether [at] is a position of this topology.
  bool isValid(Coordinate at);

  /// The cells that share a side with [at].
  List<Coordinate> neighborsOf(Coordinate at);

  /// [cell] moved by the offset [by].
  Coordinate translate(Coordinate cell, Coordinate by);

  /// [cell] turned [steps] steps around [origin]; negative steps turn back.
  Coordinate rotate(Coordinate cell, int steps);

  /// [cells] in the fixed order of this topology.
  List<Coordinate> inFixedOrder(Iterable<Coordinate> cells);

  /// The regular region of [radius] around [origin].
  Set<Coordinate> regularShape(int radius);
}
