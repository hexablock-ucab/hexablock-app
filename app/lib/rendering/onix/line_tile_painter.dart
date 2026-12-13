import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_colors.dart';
import 'onix_paint.dart';

/// Draws the Hexa Lines and Hexa Fit tiles in style 7, "outline of the same
/// color" (specification §5.2): the prototype's `tile7` (`castShadow`,
/// `side7`, `face7`), and the symbol of §14.2 when the player asks for it.
class LineTilePainter {
  /// A painter of tiles of [radius] (0.88 × the board's in Lines, 0.9 × in
  /// Fit).
  const LineTilePainter(this.radius, {this.squash = HexGeometry.boardSquash});

  /// The radius of a tile.
  final double radius;

  /// The camera squash.
  final double squash;

  /// The height of the sides.
  double get depth => radius * .19 * HexGeometry.cosOf(squash) / .6;

  double get _corner => radius * .14;

  /// The centre of the face of the tile standing at [at].
  Offset faceCentre(Offset at) => at.translate(0, -depth * .5);

  /// The tile of [color] standing at [at], with [symbol] engraved on its
  /// face when given (FR-18).
  void paint(Canvas canvas, Offset at, Color color, {OnixSymbol? symbol}) {
    final centre = faceCentre(at);
    final shape = HexGeometry.shape(centre, radius, squash, _corner);
    final k = radius / 22;
    OnixPaint.shadow(
      canvas,
      HexGeometry.shape(
        Offset(at.dx + 2.6 * k, at.dy + 2.6 * k * squash / .8),
        radius * 1.02,
        squash,
        _corner,
      ),
      .55,
    );
    _paintSides(canvas, shape, color);
    _paintFace(canvas, shape, color, centre);
    if (symbol != null) {
      OnixPaint.symbol(
        canvas,
        symbol,
        centre,
        radius * .3,
        squash,
        OnixColors.symbol(color),
        OnixColors.inkShadow(color),
      );
    }
  }

  void _paintSides(Canvas canvas, List<Offset> shape, Color color) {
    final edges = HexGeometry.edgesOf(shape);
    final left = HexGeometry.facet(edges.left, depth);
    final right = HexGeometry.facet(edges.right, depth);
    OnixPaint.fill(canvas, left, OnixColors.outlineSideLeft(color));
    OnixPaint.fill(canvas, right, OnixColors.outlineSideRight(color));
    for (final side in [left, right]) {
      OnixPaint.fillPolygonGradient(
        canvas,
        side,
        Offset.zero,
        const Offset(0, 1),
        const [Color.fromRGBO(0, 0, 0, 0), Color.fromRGBO(0, 0, 0, .3)],
        const [0, 1],
      );
    }
    OnixPaint.polyline(
      canvas,
      [for (final p in edges.lower) p.translate(0, depth)],
      const Color.fromRGBO(0, 0, 0, .55),
      .8,
    );
  }

  void _paintFace(
    Canvas canvas,
    List<Offset> shape,
    Color color,
    Offset centre,
  ) {
    final inner = HexGeometry.shape(centre, radius * .8, squash, radius * .1);
    final outline = OnixColors.outline(color);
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
      const Offset(.15, 0),
      const Offset(.85, 1),
      [OnixColors.shade(color, .1), color, OnixColors.shade(color, -.1)],
      const [0, .5, 1],
    );
    OnixPaint.fillPolygonGradient(
      canvas,
      inner,
      const Offset(.2, 0),
      const Offset(.8, 1),
      [OnixColors.shade(color, .035), OnixColors.shade(color, -.035)],
      const [0, 1],
    );
    OnixPaint.outline(
      canvas,
      inner,
      outline.withValues(alpha: .6),
      math.max(.6, radius * .028),
    );
    OnixPaint.outline(
      canvas,
      shape,
      outline,
      math.max(1, radius * .06),
      join: StrokeJoin.round,
    );
  }
}
