import 'package:material_ui/material_ui.dart';

import '../../rendering/onix/hex_geometry.dart';
import '../../rendering/onix/onix_colors.dart';
import '../../rendering/onix/onix_paint.dart';
import '../../rendering/onix/raised_tile.dart';
import 'onix_icons.dart';

/// One tile on its own with initials or an icon on it: an avatar, a rank or a
/// team member (spec §6.7).
class TileToken extends StatelessWidget {
  /// A tile of [color], [size] wide, with [label] or [icon].
  const TileToken({
    required this.color,
    this.label = '',
    this.icon = const [],
    this.size = 40,
    this.textShare = .62,
    super.key,
  });

  /// The tile color.
  final Color color;

  /// The text on it.
  final String label;

  /// The icon on it, on the 24 grid.
  final List<String> icon;

  /// The width of the tile.
  final double size;

  /// The text size as a share of the tile radius.
  final double textShare;

  @override
  Widget build(BuildContext context) {
    final radius = size * .54;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(radius * 1.732 + 4, radius * 2 * .9 + radius * .34),
        painter: _TokenPainter(color, label, icon, textShare),
      ),
    );
  }
}

class _TokenPainter extends CustomPainter {
  _TokenPainter(this.color, this.label, this.icon, this.textShare);

  final Color color;
  final String label;
  final List<String> icon;
  final double textShare;

  @override
  void paint(Canvas canvas, Size size) {
    const squash = HexGeometry.boardSquash;
    final radius = (size.width - 4) / 1.732;
    final depth = radius * .2 * HexGeometry.cosOf(squash) / .6;
    final centre = Offset(size.width / 2, radius * squash + radius * .07);
    final shape = HexGeometry.shape(centre, radius, squash, radius * .14);
    OnixPaint.shadow(
      canvas,
      HexGeometry.shape(
        centre.translate(2, depth + 2),
        radius * 1.02,
        squash,
        radius * .14,
      ),
      .45,
    );
    RaisedTile.paintSides(canvas, shape, color, depth);
    RaisedTile.paintFace(canvas, shape, color, centre, radius, squash);
    final ink = OnixColors.ink(color);
    final shade = OnixColors.inkShadow(color);
    if (icon.isEmpty) {
      final text = radius * textShare;
      OnixPaint.number(
        canvas,
        label,
        centre.dx,
        centre.dy + text * .36,
        text,
        ink,
        shade,
      );
      return;
    }
    final side = radius * 1.02;
    canvas
      ..save()
      ..translate(centre.dx - side / 2, centre.dy - side / 2)
      ..scale(side / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final data in icon) {
      canvas.drawPath(OnixIcons.pathOf(data), stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TokenPainter old) =>
      old.color != color || old.label != label || old.icon != icon;
}
