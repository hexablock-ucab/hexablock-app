import 'package:material_ui/material_ui.dart';

import '../../rendering/onix/hex_geometry.dart';
import '../../rendering/onix/onix_colors.dart';
import '../../rendering/onix/onix_paint.dart';

/// The mark of HexaBlock (spec §6.8): a hexagon with two vertical slots,
/// which leaves an H, in three layers. It is drawn as a tile.
abstract final class HexaLogo {
  /// The layers, bottom to top: lightened Abeto, Cobalto and lightened Ocre.
  static const List<Color> layers = [
    Color(0xFF3E7D46),
    Color(0xFF3450A6),
    Color(0xFFC58520),
  ];

  /// Half the width of a slot, and how far its bottom is from the centre, as
  /// shares of the radius.
  static const double slot = .17;

  static const double _slotEnd = .3;
  static const double _squash = HexGeometry.boardSquash;

  /// The outline of the H of [radius] around [centre].
  static List<Offset> outline(Offset centre, double radius) {
    const slope = 1 / 1.7320508075688772;
    const side = .5 * 1.7320508075688772;
    const corners = [
      (slot, -1 + slope * slot),
      (side, -.5),
      (side, .5),
      (slot, 1 - slope * slot),
      (slot, _slotEnd - slope * slot),
      (0.0, _slotEnd),
      (-slot, _slotEnd - slope * slot),
      (-slot, 1 - slope * slot),
      (-side, .5),
      (-side, -.5),
      (-slot, -1 + slope * slot),
      (-slot, -_slotEnd + slope * slot),
      (0.0, -_slotEnd),
      (slot, -_slotEnd + slope * slot),
    ];
    final points = [
      for (final (x, y) in corners)
        Offset(centre.dx + x * radius, centre.dy + y * radius * _squash),
    ];
    Offset toward(Offset from, Offset to, double distance) {
      final step = to - from;
      final length = step.distance;
      final cut = distance < length / 2 ? distance : length / 2;
      return from + step * (cut / length);
    }

    const segments = 4;
    final out = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      // The corners inside a slot are rounded less, so the bar stays flat.
      final inner = (i > 3 && i < 7) || i > 10;
      final round = radius * (inner ? .03 : .075);
      final at = points[i];
      final a = toward(
        at,
        points[(i + points.length - 1) % points.length],
        round,
      );
      final b = toward(at, points[(i + 1) % points.length], round);
      for (var j = 0; j <= segments; j++) {
        final w = j / segments;
        final u = 1 - w;
        out.add(a * (u * u) + at * (2 * u * w) + b * (w * w));
      }
    }
    return out;
  }

  /// The height of one layer.
  static double layerHeight(double radius) => radius * .155;

  /// The centre of the face of the mark of [radius] standing around [at].
  static Offset faceCentre(Offset at, double radius) =>
      at.translate(0, -radius * .03 - layerHeight(radius) * layers.length / 2);

  /// Draws the mark of [radius] around [at], with its shadow.
  static void paint(Canvas canvas, Offset at, double radius) {
    final base = at.translate(0, -radius * .03);
    final depth = layerHeight(radius);
    OnixPaint.shadow(
      canvas,
      outline(
        base.translate(radius * .06, depth * .5 + radius * .1),
        radius * 1.01,
      ),
      .5,
    );
    for (final (i, color) in layers.indexed) {
      final y = base.dy + depth * .5 * layers.length - (i + 1) * depth;
      final shape = outline(Offset(base.dx, y), radius);
      _paintSides(canvas, shape, depth, color);
      if (i == layers.length - 1) {
        _paintFace(canvas, shape, radius, color);
      }
    }
  }

  // The walls under every edge that faces the player, the farthest first.
  static void _paintSides(
    Canvas canvas,
    List<Offset> shape,
    double depth,
    Color color,
  ) {
    final left = OnixColors.stackSideLeft(color);
    final right = OnixColors.stackSideRight(color);
    final edges =
        [
            for (var i = 0; i < shape.length; i++)
              (shape[i], shape[(i + 1) % shape.length]),
          ].where((e) => e.$2.dx < e.$1.dx - 1e-6).toList()
          ..sort((a, b) => (a.$1.dy + a.$2.dy).compareTo(b.$1.dy + b.$2.dy));
    for (final (a, b) in edges) {
      final tone = b.dy < a.dy ? left : right;
      final wall = [a, b, b.translate(0, depth), a.translate(0, depth)];
      OnixPaint.fill(canvas, wall, tone);
      OnixPaint.outline(canvas, wall, tone, .4);
    }
  }

  // The face of a Sort tile: the inner gradient, a crown of 0.075 R inside
  // the edge and a highlight line.
  static void _paintFace(
    Canvas canvas,
    List<Offset> shape,
    double radius,
    Color color,
  ) {
    final path = HexGeometry.polygon(shape);
    final box = path.getBounds();
    final light = OnixColors.highlight(color);
    OnixPaint.fillGradient(
      canvas,
      path,
      box,
      const Offset(.1, 0),
      const Offset(.9, 1),
      [OnixColors.shade(color, .045), color, OnixColors.shade(color, -.05)],
      const [0, .5, 1],
    );
    canvas
      ..save()
      ..clipPath(path)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * .15
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              light.withValues(alpha: .95),
              light.withValues(alpha: .06),
              const Color.fromRGBO(0, 0, 0, .05),
              const Color.fromRGBO(0, 0, 0, .34),
            ],
            stops: const [0, .44, .56, 1],
          ).createShader(box),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * .016 < .8 ? .8 : radius * .016
          ..color = light.withValues(alpha: .7),
      )
      ..restore();
  }
}

/// The mark on its own, [size] wide.
class HexaLogoMark extends StatelessWidget {
  /// The mark, [size] wide.
  const HexaLogoMark({this.size = 84, super.key});

  /// The width.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(size, size * 1.16),
      painter: _LogoPainter(size / 2),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) => HexaLogo.paint(
    canvas,
    Offset(size.width / 2, size.height / 2 - 2),
    radius,
  );

  @override
  bool shouldRepaint(_LogoPainter old) => old.radius != radius;
}

/// «HexaBlock Suite», with the second word quieter (spec §2.3).
class HexaWordmark extends StatelessWidget {
  /// The name of the app.
  const HexaWordmark({
    required this.color,
    required this.muted,
    required this.style,
    super.key,
  });

  /// The color of the first word.
  final Color color;

  /// The color of the second word.
  final Color muted;

  /// Its text style.
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: 'HexaBlock ',
      style: style.copyWith(color: color),
      children: [
        TextSpan(
          text: 'Suite',
          style: TextStyle(color: muted, fontWeight: FontWeight.w400),
        ),
      ],
    ),
  );
}
