import 'coordinate.dart';
import 'topology.dart';

/// Hexagonal topology on axial coordinates `[q, r]` (ADR-0004, FR-30, FR-50,
/// FR-60, FIT-2).
///
/// Directions, in order: `[1, 0]`, `[1, -1]`, `[0, -1]`, `[-1, 0]`,
/// `[-1, 1]`, `[0, 1]`; axis `i` runs along directions `i` and `i + 3`.
/// One rotation step maps `[q, r]` to `[-r, q + r]`; six steps make a full
/// turn. Fixed order: r ascending, then q ascending. Its id is `"hex"`.
/// The composition root registers one instance in the `TopologyRegistry`.
///
/// Adapted from Red Blob Games, "Hexagonal Grids" (Amit Patel),
/// https://www.redblobgames.com/grids/hexagons/.
class HexTopology implements ITopology {
  /// Creates the topology.
  HexTopology()
    : _unitDirections = List.unmodifiable([
        Coordinate(const [1, 0]),
        Coordinate(const [1, -1]),
        Coordinate(const [0, -1]),
        Coordinate(const [-1, 0]),
        Coordinate(const [-1, 1]),
        Coordinate(const [0, 1]),
      ]);

  final List<Coordinate> _unitDirections;

  @override
  String get id => 'hex';

  @override
  int get directionCount => _unitDirections.length;

  @override
  int get axisCount => _unitDirections.length ~/ 2;

  @override
  bool isValid(Coordinate at) => at.dimension == 2;

  @override
  List<Coordinate> neighborsOf(Coordinate at) {
    _requireValid(at);
    return [for (final d in _unitDirections) _add(at, d)];
  }

  @override
  Coordinate step(Coordinate from, int towards) {
    _requireValid(from);
    return _add(from, _direction(towards));
  }

  @override
  Coordinate translate(Coordinate cell, Coordinate by) {
    _requireValid(cell);
    _requireValid(by);
    return _add(cell, by);
  }

  // Adapted from: Red Blob Games, "Hexagonal Grids", rotation,
  // https://www.redblobgames.com/grids/hexagons/#rotation
  @override
  Coordinate rotate(Coordinate cell, int steps) {
    _requireValid(cell);
    var q = cell.component(0);
    var r = cell.component(1);
    for (var i = 0; i < steps % directionCount; i++) {
      final turnedQ = -r;
      r = q + r;
      q = turnedQ;
    }
    return Coordinate([q, r]);
  }

  @override
  List<List<Coordinate>> rowsAlong(int axis, Set<Coordinate> cells) {
    if (axis < 0 || axis >= axisCount) {
      throw ArgumentError.value(axis, 'axis', 'is outside 0 .. $axisCount');
    }
    final along = _unitDirections[axis];
    final backwards = _unitDirections[axis + axisCount];
    final rows = <List<Coordinate>>[];
    for (final cell in inFixedOrder(cells)) {
      if (cells.contains(_add(cell, backwards))) {
        continue;
      }
      final row = <Coordinate>[cell];
      for (var next = _add(cell, along); cells.contains(next);) {
        row.add(next);
        next = _add(next, along);
      }
      rows.add(row);
    }
    return rows;
  }

  @override
  List<Coordinate> inFixedOrder(Iterable<Coordinate> cells) {
    final ordered = cells.toList();
    ordered.forEach(_requireValid);
    ordered.sort(_byFixedOrder);
    return ordered;
  }

  // Adapted from: Red Blob Games, "Hexagonal Grids", cube coordinates,
  // https://www.redblobgames.com/grids/hexagons/#coordinates-cube
  @override
  List<Coordinate> orderedTowards(int towards, Iterable<Coordinate> cells) {
    final direction = _direction(towards);
    int reach(Coordinate at) =>
        at.component(0) * direction.component(0) +
        at.component(1) * direction.component(1) +
        _s(at) * _s(direction);
    final ordered = cells.toList();
    ordered.forEach(_requireValid);
    ordered.sort((a, b) {
      final byReach = reach(b).compareTo(reach(a));
      return byReach != 0 ? byReach : _byFixedOrder(a, b);
    });
    return ordered;
  }

  // Adapted from: Red Blob Games, "Hexagonal Grids", range,
  // https://www.redblobgames.com/grids/hexagons/#range
  @override
  Set<Coordinate> regularShape(int radius) => {
    for (var r = -radius; r <= radius; r++)
      for (var q = -radius; q <= radius; q++)
        if ((q + r).abs() <= radius) Coordinate([q, r]),
  };

  int _byFixedOrder(Coordinate a, Coordinate b) {
    final byR = a.component(1).compareTo(b.component(1));
    return byR != 0 ? byR : a.component(0).compareTo(b.component(0));
  }

  // The third cube component, s = -q - r.
  int _s(Coordinate at) => -at.component(0) - at.component(1);

  Coordinate _add(Coordinate a, Coordinate b) => Coordinate([
    a.component(0) + b.component(0),
    a.component(1) + b.component(1),
  ]);

  Coordinate _direction(int towards) {
    if (towards < 0 || towards >= directionCount) {
      throw ArgumentError.value(
        towards,
        'towards',
        'is outside 0 .. $directionCount',
      );
    }
    return _unitDirections[towards];
  }

  // A coordinate that is not [q, r] is a bug of the caller (Design note 5).
  void _requireValid(Coordinate at) {
    if (!isValid(at)) {
      throw ArgumentError.value(at, 'at', 'is not a hex coordinate [q, r]');
    }
  }
}
