import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_paint.dart';

/// Draws the tray (specification §5.4): a rounded box with an inner shadow
/// that fades within 26 px (`trayBox`), the hexagonal wells of the Sort
/// slots and the rounded slots of Fit.
class TrayPainter {
  /// A painter with the tray fill [well] and the Sort slot fill
  /// [wellStrong].
  const TrayPainter({required this.well, required this.wellStrong});

  /// The fill of the tray (`well`).
  final Color well;

  /// The fill of a Sort slot (`well-strong`).
  final Color wellStrong;

  static const Color _border = Color.fromRGBO(255, 255, 255, .06);

  /// The tray box [rect] with corners of [radius] (26 in Lines and Sort, 22
  /// in Fit).
  void paintBox(Canvas canvas, Rect rect, double radius) {
    final box = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas
      ..drawRRect(box, Paint()..color = well)
      ..drawRRect(
        box,
        Paint()
          ..color = _border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    final inner = rect.deflate(.5);
    OnixPaint.fillGradient(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(inner, Radius.circular(radius - .5)),
      ),
      inner,
      Offset.zero,
      const Offset(0, 1),
      const [Color.fromRGBO(0, 0, 0, .3), Color.fromRGBO(0, 0, 0, 0)],
      [0, math.min(1, 26 / rect.height)],
    );
  }

  /// The well of a Sort slot at [centre], of [radius] (1.07 × the tray
  /// tile).
  void paintStackSlot(Canvas canvas, Offset centre, double radius) {
    final shape = HexGeometry.shape(
      centre,
      radius,
      HexGeometry.sortSquash,
      4.8,
    );
    OnixPaint.fill(canvas, shape, wellStrong);
    OnixPaint.outline(canvas, shape, _border, 1);
  }

  /// A Fit slot [rect].
  void paintPieceSlot(Canvas canvas, Rect rect) {
    final slot = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas
      ..drawRRect(
        slot,
        Paint()..color = const Color.fromRGBO(255, 255, 255, .025),
      )
      ..drawRRect(
        slot,
        Paint()
          ..color = const Color.fromRGBO(255, 255, 255, .07)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
  }
}
