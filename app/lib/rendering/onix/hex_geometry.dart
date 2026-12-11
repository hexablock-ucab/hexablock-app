import 'dart:math' as math;
import 'dart:ui';

/// The four edges of a rounded hexagon outline, as runs of its points.
typedef HexEdges = ({
  List<Offset> right,
  List<Offset> left,
  List<Offset> lower,
  List<Offset> upper,
});

/// The drawing geometry of the Ónix boards (specification §5.1): pointy-top
/// hexagons seen by a camera that squashes their height by a factor `s`.
///
/// Pure: no widget and no state. Translated from the prototype `ronda-2.html`
/// (`hexVerts`, `rounded`, `chains`, `facet`, `axial`, `pixToAx`, `ordered`)
/// so the outlines are the same points the approved prototype draws.
/// Axial ⇄ pixel conversion adapted from Red Blob Games, "Hexagonal Grids"
/// (Amit Patel), https://www.redblobgames.com/grids/hexagons/.
abstract final class HexGeometry {
  /// The camera of Hexa Sort (53°).
  static const double sortSquash = 0.8;

  /// The camera of Hexa Lines, Hexa Fit and Hexa Merge (64°).
  static const double boardSquash = 0.9;

  /// The segments of each rounded corner; the prototype samples its
  /// quadratic curve with four.
  static const int cornerSegments = 4;

  static const int _cornerPoints = cornerSegments + 1;

  /// √3.
  static final double sqrt3 = math.sqrt(3);

  /// The six axial neighbours, in the order the prototype walks them: edge
  /// `k` of a hexagon faces neighbour `k`.
  static const List<(int, int)> neighbours = [
    (1, -1),
    (1, 0),
    (0, 1),
    (-1, 1),
    (-1, 0),
    (0, -1),
  ];

  /// The six corners of the hexagon of radius [radius] around [centre],
  /// clockwise from the top, with the height squashed by [squash].
  static List<Offset> vertices(Offset centre, double radius, double squash) => [
    for (var k = 0; k < 6; k++)
      Offset(
        centre.dx + radius * math.cos((-90 + 60 * k) * math.pi / 180),
        centre.dy + radius * squash * math.sin((-90 + 60 * k) * math.pi / 180),
      ),
  ];

  /// [corners] with each corner replaced by a quadratic curve between the
  /// two points at [cornerRadius] along its sides, sampled in
  /// [cornerSegments] segments: five points per corner.
  static List<Offset> rounded(List<Offset> corners, double cornerRadius) {
    final n = corners.length;
    final out = <Offset>[];
    for (var i = 0; i < n; i++) {
      final p = corners[i];
      final a = _toward(p, corners[(i - 1 + n) % n], cornerRadius);
      final b = _toward(p, corners[(i + 1) % n], cornerRadius);
      for (var j = 0; j <= cornerSegments; j++) {
        final t = j / cornerSegments;
        final u = 1 - t;
        out.add(a * (u * u) + p * (2 * u * t) + b * (t * t));
      }
    }
    return out;
  }

  /// The rounded hexagon of [radius] around [centre]: thirty points.
  static List<Offset> shape(
    Offset centre,
    double radius,
    double squash,
    double cornerRadius,
  ) => rounded(vertices(centre, radius, squash), cornerRadius);

  /// The edges of a rounded hexagon [shape]: the lower right and lower left
  /// sides (where the sides of a raised tile hang), the whole lower half and
  /// the whole upper half.
  static HexEdges edgesOf(List<Offset> shape) {
    const c = _cornerPoints;
    const half = cornerSegments ~/ 2;
    return (
      right: shape.sublist(2 * c, 3 * c + half + 1),
      left: shape.sublist(3 * c + half, 5 * c),
      lower: shape.sublist(2 * c, 5 * c),
      upper: [...shape.sublist(5 * c), ...shape.sublist(0, 2 * c)],
    );
  }

  /// The band below [edge] of height [depth]: the visible side of a raised
  /// hexagon.
  static List<Offset> facet(List<Offset> edge, double depth) => [
    ...edge,
    for (final p in edge.reversed) p.translate(0, depth),
  ];

  /// The closed path through [points].
  static Path polygon(List<Offset> points) => Path()..addPolygon(points, true);

  /// The open path through [points].
  static Path polyline(List<Offset> points) =>
      Path()..addPolygon(points, false);

  /// The centre of the cell `(q, r)` on a board with cells of [radius]
  /// whose cell `(0, 0)` is at [origin].
  static Offset axialToPixel(
    Offset origin,
    double radius,
    double squash,
    int q,
    int r,
  ) => Offset(
    origin.dx + radius * sqrt3 * (q + r / 2),
    origin.dy + 1.5 * radius * squash * r,
  );

  /// The cell under [point], by cube rounding.
  static (int, int) pixelToAxial(
    Offset point,
    Offset origin,
    double radius,
    double squash,
  ) {
    final r = (point.dy - origin.dy) / (1.5 * radius * squash);
    final q = (point.dx - origin.dx) / (radius * sqrt3) - r / 2;
    var rx = q.round();
    var rz = r.round();
    final ry = (-q - r).round();
    final dx = (rx - q).abs();
    final dz = (rz - r).abs();
    final dy = (ry + q + r).abs();
    if (dx > dy && dx > dz) {
      rx = -ry - rz;
    } else if (dy <= dz) {
      rz = -rx - ry;
    }
    return (rx, rz);
  }

  /// [cells] in painting order: rows top to bottom, then left to right, so
  /// the sides of a tile never cover the one in front of it.
  static List<(int, int)> ordered(Iterable<(int, int)> cells) =>
      cells.toList()..sort((a, b) {
        final byRow = a.$2.compareTo(b.$2);
        return byRow != 0 ? byRow : a.$1.compareTo(b.$1);
      });

  /// The vertical squash `√(1 − s²)` the side heights scale with.
  static double cosOf(double squash) => math.sqrt(1 - squash * squash);

  static Offset _toward(Offset p, Offset q, double distance) {
    final d = q - p;
    final length = d.distance;
    final k = math.min(distance, length / 2) / length;
    return p + d * k;
  }
}
