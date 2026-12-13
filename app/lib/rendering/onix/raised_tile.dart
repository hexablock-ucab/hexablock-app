import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_colors.dart';
import 'onix_paint.dart';

/// Style B, "tonal reflection", of the Sort and Merge tiles (specification
/// §5.2): the sides (`sideB`) and the face (`faceB`) of the prototype.
abstract final class RaisedTile {
  /// The left and right sides hanging [depth] below the outline [shape],
  /// with their highlight gradient, the dark bottom line and the light edge.
  static void paintSides(
    Canvas canvas,
    List<Offset> shape,
    Color color,
    double depth,
  ) {
    final edges = HexGeometry.edgesOf(shape);
    final left = HexGeometry.facet(edges.left, depth);
    final right = HexGeometry.facet(edges.right, depth);
    final light = OnixColors.highlight(color);
    OnixPaint.fill(canvas, left, OnixColors.stackSideLeft(color));
    OnixPaint.fill(canvas, right, OnixColors.stackSideRight(color));
    for (final side in [left, right]) {
      OnixPaint.fillPolygonGradient(
        canvas,
        side,
        Offset.zero,
        const Offset(0, 1),
        [
          light.withValues(alpha: .32),
          light.withValues(alpha: 0),
          const Color.fromRGBO(0, 0, 0, .3),
        ],
        const [0, .38, 1],
      );
    }
    OnixPaint.polyline(
      canvas,
      [for (final p in edges.lower) p.translate(0, depth)],
      const Color.fromRGBO(0, 0, 0, .55),
      .8,
    );
    OnixPaint.polyline(
      canvas,
      [for (final p in edges.lower) p.translate(0, .9)],
      light.withValues(alpha: .5),
      .6,
    );
  }

  /// The face [shape] of a tile of [radius] around [centre]: the base color,
  /// a crown down to an inner hexagon of 0.82 R with a diagonal reflection,
  /// the inner gradient and its light upper and dark lower edges.
  static void paintFace(
    Canvas canvas,
    List<Offset> shape,
    Color color,
    Offset centre,
    double radius,
    double squash,
  ) {
    final inner = HexGeometry.shape(centre, radius * .82, squash, radius * .1);
    final innerEdges = HexGeometry.edgesOf(inner);
    final light = OnixColors.highlight(color);
    OnixPaint.fill(canvas, shape, color);
    final outer = HexGeometry.polygon(shape);
    final crown = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(outer, Offset.zero)
      ..addPath(HexGeometry.polygon(inner), Offset.zero);
    OnixPaint.fillGradient(
      canvas,
      crown,
      outer.getBounds(),
      Offset.zero,
      const Offset(1, 1),
      [
        light.withValues(alpha: .95),
        light.withValues(alpha: .06),
        const Color.fromRGBO(0, 0, 0, .05),
        const Color.fromRGBO(0, 0, 0, .34),
      ],
      const [0, .44, .56, 1],
    );
    OnixPaint.fillPolygonGradient(
      canvas,
      inner,
      const Offset(.1, 0),
      const Offset(.9, 1),
      [OnixColors.shade(color, .045), color, OnixColors.shade(color, -.05)],
      const [0, .5, 1],
    );
    OnixPaint.polyline(
      canvas,
      innerEdges.upper,
      light.withValues(alpha: .55),
      .7,
    );
    OnixPaint.polyline(
      canvas,
      innerEdges.lower,
      const Color.fromRGBO(0, 0, 0, .22),
      .7,
    );
  }
}
