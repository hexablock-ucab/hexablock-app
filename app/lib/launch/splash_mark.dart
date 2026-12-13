import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../common/onix/hexa_logo.dart';
import '../rendering/onix/board_plate_painter.dart';
import '../rendering/onix/hex_geometry.dart';

/// The mark of the loading screen on the empty plate that waits for it (spec
/// §6.8). The plate alone is the first frame, which the launch image of each
/// platform repeats.
class SplashMarkPainter extends CustomPainter {
  /// The mark as far in as [left], [right] and [bar] say, with the sheen at
  /// [sheen], if any.
  const SplashMarkPainter({
    this.left = 0,
    this.right = 0,
    this.bar = 0,
    this.sheen,
  });

  /// How far in the left column is.
  final double left;

  /// How far in the right column is.
  final double right;

  /// How far down the bar is.
  final double bar;

  /// How far across the mark the sheen is.
  final double? sheen;

  /// The radius of the mark.
  static const double radius = 66;

  /// The room the painter takes; the plate is centred in it.
  static const Size room = Size(240, 224);

  static const double _travel = 30;
  static const PlateColors _plate = (
    plate: Color(0xFF17191C),
    sideLeft: Color(0xFF0F1012),
    sideRight: Color(0xFF0A0B0C),
    well: Color(0xFF0B0C0E),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    const BoardPlatePainter(_plate)
        .paint(canvas, [centre], radius * 1.2, HexGeometry.boardSquash);
    final mark = centre.translate(0, -12);
    const half = HexaLogo.slot * radius;
    const top = -200.0;
    const bottom = 500.0;
    _column(
      canvas,
      mark,
      Rect.fromLTRB(top, top, mark.dx - half, bottom),
      left,
      Offset(-_travel * (1 - left), 0),
    );
    _column(
      canvas,
      mark,
      Rect.fromLTRB(mark.dx + half, top, bottom, bottom),
      right,
      Offset(_travel * (1 - right), 0),
    );
    _column(
      canvas,
      mark,
      Rect.fromLTRB(mark.dx - half - .6, top, mark.dx + half + .6, bottom),
      bar,
      Offset(0, -_travel * (1 - bar)),
    );
    if (sheen case final at?) {
      _paintSheen(canvas, mark, at, size.height);
    }
  }

  // The part of the mark inside [slice], [shift]ed and as visible as [shown].
  static void _column(
    Canvas canvas,
    Offset mark,
    Rect slice,
    double shown,
    Offset shift,
  ) {
    if (shown <= 0) {
      return;
    }
    canvas
      ..saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, shown.clamp(0, 1)),
      )
      ..translate(shift.dx, shift.dy)
      ..clipRect(slice);
    HexaLogo.paint(canvas, mark, radius);
    canvas.restore();
  }

  static void _paintSheen(
    Canvas canvas,
    Offset mark,
    double at,
    double height,
  ) {
    final face = HexGeometry.polygon(
      HexaLogo.outline(HexaLogo.faceCentre(mark, radius), radius),
    );
    final left = mark.dx - radius - 70 + 212 * at;
    final band = Rect.fromLTWH(left, 0, 64, height);
    canvas
      ..save()
      ..clipPath(face)
      ..drawRect(
        band,
        Paint()
          ..shader = ui.Gradient.linear(
            band.topLeft,
            Offset(band.right, band.top + band.height * .35),
            const [
              Color.fromRGBO(255, 255, 255, 0),
              Color.fromRGBO(255, 255, 255, .75),
              Color.fromRGBO(255, 255, 255, 0),
            ],
            const [0, .5, 1],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SplashMarkPainter old) =>
      old.left != left ||
      old.right != right ||
      old.bar != bar ||
      old.sheen != sheen;
}
