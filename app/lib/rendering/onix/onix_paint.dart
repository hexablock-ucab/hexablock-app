import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import 'hex_geometry.dart';

/// The solid symbols of the Sort tiles, one per color (specification §5.2,
/// NFR-07c), in a box from −1 to 1. Paths of the prototype's `SH` object.
enum OnixSymbol {
  /// Granate.
  crescent,

  /// Ocre.
  diamond,

  /// Hueso.
  bar,

  /// Abeto.
  circle,

  /// Cobalto.
  triangle,

  /// Ciruela.
  plus;

  /// The symbol of the tile color named by the palette key [key] (`red`,
  /// `orange`, `yellow`, `green`, `cyan`, `violet`), or null.
  static OnixSymbol? ofKey(String key) => switch (key) {
    'red' => crescent,
    'orange' => diamond,
    'yellow' => bar,
    'green' => circle,
    'cyan' => triangle,
    'violet' => plus,
    _ => null,
  };

  /// The symbol in its unit box.
  Path unitPath() => switch (this) {
    circle =>
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: .56)),
    triangle =>
      Path()
        ..moveTo(0, -.7)
        ..lineTo(.64, .44)
        ..lineTo(-.64, .44)
        ..close(),
    diamond =>
      Path()
        ..moveTo(0, -.74)
        ..lineTo(.56, 0)
        ..lineTo(0, .74)
        ..lineTo(-.56, 0)
        ..close(),
    plus =>
      Path()..addPolygon(const [
        Offset(-.17, -.64),
        Offset(.17, -.64),
        Offset(.17, -.17),
        Offset(.64, -.17),
        Offset(.64, .17),
        Offset(.17, .17),
        Offset(.17, .64),
        Offset(-.17, .64),
        Offset(-.17, .17),
        Offset(-.64, .17),
        Offset(-.64, -.17),
        Offset(-.17, -.17),
      ], true),
    bar =>
      Path()..addRRect(
        RRect.fromLTRBR(-.68, -.19, .68, .19, const Radius.circular(.07)),
      ),
    crescent =>
      Path()
        ..moveTo(.16, -.64)
        ..arcToPoint(
          const Offset(.16, .64),
          radius: const Radius.circular(.66),
          largeArc: true,
          clockwise: false,
        )
        ..arcToPoint(const Offset(.16, -.64), radius: const Radius.circular(.8))
        ..close(),
  };
}

/// The drawing operations the Ónix painters share: they reproduce the SVG
/// primitives of the prototype (`poly`, `pline`, gradients in the shape's
/// bounding box, the 2.6 blur, the engraved glyphs and numbers).
abstract final class OnixPaint {
  /// The blur of every cast shadow (`feGaussianBlur stdDeviation="2.6"`).
  static const double shadowBlur = 2.6;

  /// Fills the polygon through [points] with [color].
  static void fill(Canvas canvas, List<Offset> points, Color color) =>
      canvas.drawPath(HexGeometry.polygon(points), Paint()..color = color);

  /// Fills [path] with a linear gradient given, like an SVG gradient in
  /// `objectBoundingBox` units, from [from] to [to] inside [box] (both in
  /// the unit square), with [colors] at [stops].
  static void fillGradient(
    Canvas canvas,
    Path path,
    Rect box,
    Offset from,
    Offset to,
    List<Color> colors,
    List<double> stops,
  ) {
    final matrix = Float64List.fromList([
      box.width, 0, 0, 0, //
      0, box.height, 0, 0, //
      0, 0, 1, 0, //
      box.left, box.top, 0, 1, //
    ]);
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          from,
          to,
          colors,
          stops,
          TileMode.clamp,
          matrix,
        ),
    );
  }

  /// Fills the polygon through [points] with a gradient in its own bounding
  /// box.
  static void fillPolygonGradient(
    Canvas canvas,
    List<Offset> points,
    Offset from,
    Offset to,
    List<Color> colors,
    List<double> stops,
  ) {
    final path = HexGeometry.polygon(points);
    fillGradient(canvas, path, path.getBounds(), from, to, colors, stops);
  }

  /// Strokes the open line through [points] with round joins and caps.
  static void polyline(
    Canvas canvas,
    List<Offset> points,
    Color color,
    double width,
  ) => canvas.drawPath(
    HexGeometry.polyline(points),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round,
  );

  /// Strokes the closed outline through [points].
  static void outline(
    Canvas canvas,
    List<Offset> points,
    Color color,
    double width, {
    StrokeJoin join = StrokeJoin.miter,
  }) => canvas.drawPath(
    HexGeometry.polygon(points),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = join,
  );

  /// A black shadow of [points], [opacity] strong, blurred like the
  /// prototype's `#blur` filter.
  static void shadow(Canvas canvas, List<Offset> points, double opacity) =>
      canvas.drawPath(
        HexGeometry.polygon(points),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, shadowBlur),
      );

  /// [symbol] at [centre], [size] wide per unit, its height squashed by
  /// [squash], in [ink] over a copy 0.7 higher in [engraving] (`inlay`).
  static void symbol(
    Canvas canvas,
    OnixSymbol symbol,
    Offset centre,
    double size,
    double squash,
    Color ink,
    Color engraving,
  ) {
    final unit = symbol.unitPath();
    for (final (dy, color) in [(-0.7, engraving), (0.0, ink)]) {
      final matrix = Float64List.fromList([
        size, 0, 0, 0, //
        0, size * squash, 0, 0, //
        0, 0, 1, 0, //
        centre.dx, centre.dy + dy, 0, 1, //
      ]);
      canvas.drawPath(unit.transform(matrix), Paint()..color = color);
    }
  }

  /// [text] centred on [x] with its alphabetic baseline on [baseline], in
  /// Geist 600 of [size], in [ink] over a copy 0.7 higher in [engraving]
  /// (`numSvg`, `numText`).
  static void number(
    Canvas canvas,
    String text,
    double x,
    double baseline,
    double size,
    Color ink,
    Color engraving,
  ) {
    for (final (dy, color) in [(-0.7, engraving), (0.0, ink)]) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontFamily: HexaBlockTheme.fontFamily,
            fontSize: size,
            fontWeight: FontWeight.w600,
            fontFeatures: HexaBlockTheme.tabularFigures,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final ascent = painter.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      painter.paint(
        canvas,
        Offset(x - painter.width / 2, baseline + dy - ascent),
      );
      painter.dispose();
    }
  }
}
