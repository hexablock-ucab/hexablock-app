import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_icons.dart';
import '../rendering/onix/onix_colors.dart';
import '../rendering/onix/onix_paint.dart';
import 'level_tile_look.dart';

/// One level on the board: a tile with its number and stars when it can be
/// played, or the empty cell with its number and a padlock when it cannot
/// (spec §6.7). The state reads by shape, never by color alone (NFR-07c).
class LevelCellPainter extends CustomPainter {
  /// The level [number] on a board of cells of [radius], drawn with [look] in
  /// [color]; the canvas centre is the cell centre.
  const LevelCellPainter({
    required this.look,
    required this.radius,
    required this.number,
    required this.color,
    required this.locked,
    required this.stars,
    required this.saved,
  });

  /// How the game draws its tiles.
  final ILevelTileLook look;

  /// The radius of a cell.
  final double radius;

  /// The level number.
  final int number;

  /// The color of the tile.
  final Color color;

  /// Whether the level cannot be played yet.
  final bool locked;

  /// The stars earned, 0 when the level is not completed.
  final int stars;

  /// Whether the level has a saved game.
  final bool saved;

  static const Color _lockedInk = Color(0xFF8C8881);

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero);
    if (locked) {
      _text(
        canvas,
        at.translate(0, -radius * .02),
        radius * .36,
        _lockedInk,
        _lockedInk,
      );
      _icon(
        canvas,
        OnixIcons.lock,
        at.translate(0, radius * .3),
        radius * .3,
        _lockedInk,
        strokeWidth: 2,
      );
      return;
    }
    final face = look.paint(canvas, at, radius, color, stars);
    final scale = look.inkScale;
    final completed = stars > 0;
    final ink = OnixColors.ink(color);
    final engraving = OnixColors.inkShadow(color);
    if (saved) {
      final mark = face.translate(0, -radius * .54 * scale);
      for (final (dy, tone) in [(-0.7, engraving), (0.0, ink)]) {
        _icon(
          canvas,
          OnixIcons.bookmark,
          mark.translate(0, dy),
          radius * .22,
          tone,
          fill: true,
          strokeWidth: 1.2,
        );
      }
    }
    final size_ = radius * (completed ? .46 : .54) * scale;
    final lift =
        (completed ? -radius * .1 * scale : 0.0) + (saved ? radius * .03 : 0);
    _text(canvas, face.translate(0, lift), size_, ink, engraving);
    if (!completed) {
      return;
    }
    final side = radius * .24;
    for (var i = 0; i < 3; i++) {
      final earned = i < stars;
      _icon(
        canvas,
        OnixIcons.star,
        face.translate((i - 1) * side * 1.12, radius * .42 * scale),
        side,
        earned ? ink : ink.withValues(alpha: .8),
        fill: earned,
        strokeWidth: earned ? 1.4 : 1.8,
      );
    }
  }

  void _text(Canvas canvas, Offset at, double size, Color ink, Color shade) =>
      OnixPaint.number(
        canvas,
        '$number',
        at.dx,
        at.dy + size * .36,
        size,
        ink,
        shade,
      );

  // An icon of the 24 grid, [side] wide, centred on [at].
  void _icon(
    Canvas canvas,
    List<String> paths,
    Offset at,
    double side,
    Color color, {
    bool fill = false,
    double strokeWidth = 1.7,
  }) {
    canvas
      ..save()
      ..translate(at.dx - side / 2, at.dy - side / 2)
      ..scale(side / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = math.max(.1, strokeWidth)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final data in paths) {
      final path = OnixIcons.pathOf(data);
      if (fill) {
        canvas.drawPath(path, Paint()..color = color);
      }
      canvas.drawPath(path, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LevelCellPainter old) =>
      old.radius != radius ||
      old.number != number ||
      old.color != color ||
      old.locked != locked ||
      old.stars != stars ||
      old.saved != saved ||
      old.look != look;
}
