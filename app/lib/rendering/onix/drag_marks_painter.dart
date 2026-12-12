import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_paint.dart';

/// The marks of a drag on the Ónix board (specification §7.1), translated
/// from the prototype's `ghostG3`, `ghostNo`, `slotDash` and `pieceShadow`:
/// where a piece would land, where it does not fit, the slot it left and its
/// shadow while held.
class DragMarksPainter {
  /// The marks of cells of [radius] on a board squashed by [squash].
  const DragMarksPainter(this.radius, this.squash);

  /// The cell radius.
  final double radius;

  /// The camera squash of the board.
  final double squash;

  /// The ivory of the outlines.
  static const Color ivory = Color(0xFFF3EEE4);

  /// The color that only says «no».
  static const Color no = Color(0xFFE07A62);

  /// The G3 silhouette: each of [cells] (keyed by axial `(q, r)` with
  /// centres from [centreOf]) filled with [color] at 30 %, and a double ivory
  /// stroke on the outer sides of the figure only, all [opacity] strong.
  void paintFits(
    Canvas canvas,
    List<(int, int)> cells,
    Offset Function((int, int) cell) centreOf,
    Color color,
    double opacity,
  ) {
    if (opacity <= 0 || cells.isEmpty) {
      return;
    }
    final set = cells.toSet();
    final body = Path();
    final rim = Path();
    for (final cell in cells) {
      final v = HexGeometry.vertices(centreOf(cell), radius * .97, squash);
      body.addPolygon(v, true);
      for (var k = 0; k < 6; k++) {
        final (dq, dr) = HexGeometry.neighbours[k];
        if (!set.contains((cell.$1 + dq, cell.$2 + dr))) {
          rim
            ..moveTo(v[k].dx, v[k].dy)
            ..lineTo(v[(k + 1) % 6].dx, v[(k + 1) % 6].dy);
        }
      }
    }
    canvas.drawPath(
      body,
      Paint()..color = color.withValues(alpha: .3 * opacity),
    );
    _glow(canvas, rim, opacity, wide: 3.5, halo: .22, thin: 1.4, line: 1);
  }

  /// Where a stack would land: the well of each cell of [centres] (0.9 of
  /// the radius) filled with [color] at 30 % inside the double ivory stroke,
  /// all [opacity] strong (spec §7.2).
  void paintLanding(
    Canvas canvas,
    Iterable<Offset> centres,
    Color color,
    double opacity,
  ) {
    if (opacity <= 0) {
      return;
    }
    for (final c in centres) {
      final well = HexGeometry.polygon(
        HexGeometry.shape(c, radius * .9, squash, radius * .12),
      );
      canvas.drawPath(
        well,
        Paint()..color = color.withValues(alpha: .3 * opacity),
      );
      _glow(canvas, well, opacity, wide: 3.5, halo: .22, thin: 1.4, line: 1);
    }
  }

  /// The frame around a row of cells a drop would fill, from the cell
  /// centred on [first] to the one on [last], all [opacity] strong (the
  /// prototype's `capsule`).
  void paintRowFrame(Canvas canvas, Offset first, Offset last, double opacity) {
    if (opacity <= 0) {
      return;
    }
    final half = radius * 1.02;
    final along = last - first;
    canvas
      ..save()
      ..translate(first.dx, first.dy)
      ..rotate(along.direction);
    final frame = Path()
      ..addRRect(
        RRect.fromLTRBR(
          -half * .95,
          -half,
          along.distance + half * .95,
          half,
          Radius.circular(half * .5),
        ),
      );
    _glow(canvas, frame, opacity, wide: 3, halo: .45, thin: 1, line: .85);
    canvas.restore();
  }

  // A thin ivory stroke over a wide blurred one.
  /// A ring that widens from the cell centred on [at] to 1.8 times its
  /// radius while it fades, [progress] of the way.
  void paintRing(Canvas canvas, Offset at, double progress) => canvas.drawPath(
    Path()..addPolygon(
      HexGeometry.vertices(
        at.translate(0, -radius * .15),
        radius * (1 + .8 * progress),
        squash,
      ),
      true,
    ),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = ivory.withValues(alpha: .6 * (1 - progress)),
  );

  static void _glow(
    Canvas canvas,
    Path path,
    double opacity, {
    required double wide,
    required double halo,
    required double thin,
    required double line,
  }) {
    Paint stroke(double width, double alpha) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = ivory.withValues(alpha: alpha * opacity);
    canvas
      ..drawPath(
        path,
        stroke(wide, halo)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(path, stroke(wide, halo))
      ..drawPath(path, stroke(thin, line));
  }

  /// The «does not fit» marks: a dashed rounded outline in [no] over a
  /// [fill] on each of [cells] centred at [centres], and a cross on each of
  /// the [blocked] centres, all [opacity] strong.
  void paintDoesNotFit(
    Canvas canvas,
    Iterable<Offset> centres,
    Iterable<Offset> blocked,
    Color fill,
    double opacity,
  ) {
    if (opacity <= 0) {
      return;
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = no.withValues(alpha: opacity);
    final body = Paint()..color = fill.withValues(alpha: fill.a * opacity);
    for (final c in centres) {
      final outline = HexGeometry.polygon(
        HexGeometry.shape(c, radius * .86, squash, radius * .12),
      );
      canvas
        ..drawPath(outline, body)
        ..drawPath(dashed(outline, 3, 2.4), stroke);
    }
    final cross = Paint()
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = no.withValues(alpha: opacity);
    final k = radius * .3;
    for (final c in blocked) {
      canvas
        ..drawLine(
          c + Offset(-k, -k * squash),
          c + Offset(k, k * squash),
          cross,
        )
        ..drawLine(
          c + Offset(k, -k * squash),
          c + Offset(-k, k * squash),
          cross,
        );
    }
  }

  /// The dashed outline a lifted piece leaves in its tray slot, one rounded
  /// hexagon per centre.
  void paintSlot(Canvas canvas, Iterable<Offset> centres) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color.fromRGBO(255, 255, 255, .3);
    final body = Paint()..color = const Color.fromRGBO(255, 255, 255, .025);
    for (final c in centres) {
      final outline = HexGeometry.polygon(
        HexGeometry.shape(c, radius * .84, squash, 2),
      );
      canvas
        ..drawPath(outline, body)
        ..drawPath(dashed(outline, 2.5, 2.5), stroke);
    }
  }

  /// The blurred black shadow of a tile of [tileRadius] under each centre,
  /// [opacity] strong (the prototype's `tsh` sprite).
  void paintShadow(
    Canvas canvas,
    Iterable<Offset> centres,
    double tileRadius,
    double opacity,
  ) {
    for (final c in centres) {
      OnixPaint.shadow(
        canvas,
        HexGeometry.shape(c, tileRadius * .98, squash, 3),
        opacity,
      );
    }
  }

  /// [path] cut into dashes of [on] with gaps of [off], like a canvas line
  /// dash.
  static Path dashed(Path path, double on, double off) {
    final out = Path();
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        out.addPath(metric.extractPath(d, d + on), Offset.zero);
        d += on + off;
      }
    }
    return out;
  }
}
