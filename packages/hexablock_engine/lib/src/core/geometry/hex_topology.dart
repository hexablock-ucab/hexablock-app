import '../errors/invalid_value_error.dart';
import 'coordinate.dart';
import 'topology.dart';

/// Hexagonal topology on axial coordinates `[q, r]`.
///
/// One rotation step maps `[q, r]` to `[-r, q + r]`; the fixed order is r
/// ascending, then q ascending. Adapted from Red Blob Games, "Hexagonal
/// Grids" (Amit Patel), https://www.redblobgames.com/grids/hexagons/.
class HexTopology implements ITopology {
  /// Creates the topology; the composition root registers one instance.
  HexTopology();

  static final List<Coordinate> _unitDirections = [
    Coordinate(const [1, 0]),
    Coordinate(const [1, -1]),
    Coordinate(const [0, -1]),
    Coordinate(const [-1, 0]),
    Coordinate(const [-1, 1]),
    Coordinate(const [0, 1]),
  ];

  static const int _fullTurn = 6;

  @override
  String get id => 'hex';

  @override
  Coordinate get origin => Coordinate(const [0, 0]);

  /// The q component of [at].
  int q(Coordinate at) => at.components[0];

  /// The r component of [at].
  int r(Coordinate at) => at.components[1];

  @override
  bool isValid(Coordinate at) => at.components.length == 2;

  @override
  List<Coordinate> neighborsOf(Coordinate at) {
    _requireValid(at);
    return [for (final d in _unitDirections) translate(at, d)];
  }

  @override
  Coordinate translate(Coordinate cell, Coordinate by) {
    _requireValid(cell);
    _requireValid(by);
    return Coordinate([q(cell) + q(by), r(cell) + r(by)]);
  }

  @override
  Coordinate rotate(Coordinate cell, int steps) {
    _requireValid(cell);
    var cq = q(cell);
    var cr = r(cell);
    for (var i = 0; i < steps % _fullTurn; i++) {
      final nq = -cr;
      final nr = cq + cr;
      cq = nq;
      cr = nr;
    }
    return Coordinate([cq, cr]);
  }

  @override
  List<Coordinate> inFixedOrder(Iterable<Coordinate> cells) {
    final ordered = cells.toList();
    for (final cell in ordered) {
      _requireValid(cell);
    }
    ordered.sort((a, b) {
      final byR = r(a).compareTo(r(b));
      return byR != 0 ? byR : q(a).compareTo(q(b));
    });
    return ordered;
  }

  @override
  Set<Coordinate> regularShape(int radius) {
    if (radius < 0) {
      throw InvalidValueError('radius $radius is below 0');
    }
    return {
      for (var cr = -radius; cr <= radius; cr++)
        for (var cq = -radius; cq <= radius; cq++)
          if ((cq + cr).abs() <= radius) Coordinate([cq, cr]),
    };
  }

  void _requireValid(Coordinate at) {
    if (!isValid(at)) {
      throw InvalidValueError('$at is not a hex coordinate [q, r]', 'L2');
    }
  }
}
