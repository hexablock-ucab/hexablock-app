import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_paint.dart';

/// The colors of a board plate, from the theme's tokens.
typedef PlateColors = ({
  Color plate,
  Color sideLeft,
  Color sideRight,
  Color well,
});

/// Draws the board plate (specification §5.3): one raised hexagon of 1.07 R
/// per cell, joined under one shadow, and a well of 0.9 R on each. The
/// prototype's `boardSort` (Sort camera) and `boardS` (the others).
class BoardPlatePainter {
  /// A painter with [colors]; [stacks] selects the Sort plate (thinner
  /// sides, the lighter well and its softer edges).
  const BoardPlatePainter(this.colors, {this.stacks = false});

  /// The plate, side and well colors.
  final PlateColors colors;

  /// Whether the board holds Sort stacks.
  final bool stacks;

  /// The plate under the cells at [centres] (in paint order) of [radius],
  /// seen with [squash].
  void paint(
    Canvas canvas,
    List<Offset> centres,
    double radius,
    double squash,
  ) {
    final plateRadius = radius * 1.07;
    final plateCorner = plateRadius * .14;
    final depth = stacks
        ? 7 * squash
        : 7 * HexGeometry.cosOf(squash) / .6 * math.min(1, radius / 30);
    final sides = <List<Offset>>[];
    final tops = <List<Offset>>[];
    for (final centre in centres) {
      final shape = HexGeometry.shape(centre, plateRadius, squash, plateCorner);
      final edges = HexGeometry.edgesOf(shape);
      sides
        ..add(HexGeometry.facet(edges.left, depth))
        ..add(HexGeometry.facet(edges.right, depth));
      tops.add(shape);
    }
    final silhouette = Path();
    for (final points in [...sides, ...tops]) {
      silhouette.addPolygon(points, true);
    }
    canvas.drawPath(
      silhouette.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color.fromRGBO(0, 0, 0, .5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    for (var i = 0; i < sides.length; i++) {
      OnixPaint.fill(
        canvas,
        sides[i],
        i.isEven ? colors.sideLeft : colors.sideRight,
      );
    }
    for (final top in tops) {
      OnixPaint.fill(canvas, top, colors.plate);
    }
    for (final centre in centres) {
      paintWell(canvas, centre, radius, squash);
    }
  }

  /// The empty well of the cell of [radius] at [centre].
  void paintWell(Canvas canvas, Offset centre, double radius, double squash) {
    final well = HexGeometry.shape(centre, radius * .9, squash, radius * .12);
    final edges = HexGeometry.edgesOf(well);
    OnixPaint.fill(canvas, well, colors.well);
    OnixPaint.polyline(
      canvas,
      edges.upper,
      Color.fromRGBO(0, 0, 0, stacks ? .7 : .75),
      1.4,
    );
    OnixPaint.polyline(
      canvas,
      edges.lower,
      Color.fromRGBO(255, 255, 255, stacks ? .06 : .07),
      1,
    );
  }
}
