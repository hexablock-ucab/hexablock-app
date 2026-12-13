import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_icons.dart';
import '../rendering/onix/board_plate_painter.dart';
import '../rendering/onix/hex_geometry.dart';
import '../rendering/onix/line_tile_painter.dart';
import '../rendering/onix/onix_colors.dart';
import '../rendering/onix/onix_paint.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';

/// The seven cells of the account (spec §6.7): the player on the centre tile
/// and, once signed in, a ring of the six colors around it.
class AccountRosette extends StatefulWidget {
  /// The rosette of cells of [radius].
  const AccountRosette({
    required this.radius,
    this.initial = '',
    this.full = false,
    this.dim = false,
    this.chasing = false,
    super.key,
  });

  /// The radius of a cell.
  final double radius;

  /// The letter of the player; empty draws the account icon.
  final String initial;

  /// Whether the ring of tiles is there.
  final bool full;

  /// Whether the ring is faded: the progress is not saved.
  final bool dim;

  /// Whether a light runs around the ring: the progress is being saved.
  final bool chasing;

  @override
  State<AccountRosette> createState() => _AccountRosetteState();
}

class _AccountRosetteState extends State<AccountRosette>
    with TickerProviderStateMixin {
  // The ring comes in one tile after another.
  static final Duration _entrance =
      OnixMotion.tileIn + OnixMotion.podiumStagger * 6;

  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: _entrance,
  );
  late final AnimationController _chase = AnimationController(
    vsync: this,
    duration: OnixMotion.rosetteChase,
  );

  @override
  void initState() {
    super.initState();
    _in.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(AccountRosette old) {
    super.didUpdateWidget(old);
    if (widget.full && !old.full) {
      _in.forward(from: 0);
    }
    _follow();
  }

  void _follow() {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _in.value = 1;
    }
    if (widget.chasing && !still) {
      if (!_chase.isAnimating) {
        _chase.repeat();
      }
    } else {
      _chase
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _chase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final radius = widget.radius;
    return ExcludeSemantics(
      child: CustomPaint(
        key: ScreenKeys.accountRosette(widget.initial),
        size: Size(
          radius * math.sqrt(3) * 3.2,
          radius * HexGeometry.boardSquash * 5.2,
        ),
        painter: _RosettePainter(
          (
            plate: colors.color('plate'),
            sideLeft: colors.color('plate-side-left'),
            sideRight: colors.color('plate-side-right'),
            well: colors.color('cell-empty'),
          ),
          centre: colors.color('tile-yellow'),
          ring: [
            for (final name in const [
              'red',
              'orange',
              'yellow',
              'green',
              'cyan',
              'violet',
            ])
              colors.color('tile-$name'),
          ],
          radius: radius,
          initial: widget.initial,
          full: widget.full,
          dim: widget.dim,
          entrance: _in,
          chase: _chase,
          chasing: _chase.isAnimating,
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  _RosettePainter(
    this.plate, {
    required this.centre,
    required this.ring,
    required this.radius,
    required this.initial,
    required this.full,
    required this.dim,
    required this.entrance,
    required this.chase,
    required this.chasing,
  }) : super(repaint: Listenable.merge([entrance, chase]));

  final PlateColors plate;
  final Color centre;
  final List<Color> ring;
  final double radius;
  final String initial;
  final bool full;
  final bool dim;
  final Animation<double> entrance;
  final Animation<double> chase;
  final bool chasing;

  @override
  void paint(Canvas canvas, Size size) {
    const squash = HexGeometry.boardSquash;
    final middle = Offset(size.width / 2, size.height / 2 - radius * .04);
    final dx = radius * math.sqrt(3);
    final dy = radius * 1.5 * squash;
    // The six neighbours, clockwise from the top right.
    final around = [
      middle.translate(dx / 2, -dy),
      middle.translate(dx, 0),
      middle.translate(dx / 2, dy),
      middle.translate(-dx / 2, dy),
      middle.translate(-dx, 0),
      middle.translate(-dx / 2, -dy),
    ];
    BoardPlatePainter(plate)
        .paint(canvas, [...around, middle]..sort(_byRow), radius, squash);
    if (full) {
      final total = _AccountRosetteState._entrance.inMicroseconds;
      // The farthest tiles first, so that the near ones cover them.
      for (final i in const [5, 0, 4, 1, 3, 2]) {
        final start = OnixMotion.podiumStagger.inMicroseconds * i;
        final at =
            (entrance.value * total - start) / OnixMotion.tileIn.inMicroseconds;
        if (at <= 0) {
          continue;
        }
        var strength = dim ? .45 : 1.0;
        if (chasing) {
          final behind = (chase.value - i / 6) % 1;
          strength = .45 + .55 * math.max(0, 1 - behind * 3);
        }
        final scale = OnixMotion.easeOutBack.transform(at.clamp(0, 1));
        final spot = around[i];
        canvas
          ..saveLayer(
            Rect.fromCircle(center: spot, radius: radius * 1.6),
            Paint()..color = Color.fromRGBO(0, 0, 0, strength),
          )
          ..translate(spot.dx, spot.dy)
          ..scale(scale)
          ..translate(-spot.dx, -spot.dy);
        LineTilePainter(radius * .9).paint(canvas, spot, ring[i]);
        canvas.restore();
      }
    }
    final tile = LineTilePainter(radius * .96);
    tile.paint(canvas, middle, centre);
    final face = tile.faceCentre(middle);
    final ink = OnixColors.ink(centre);
    if (initial.isNotEmpty) {
      final text = radius * .7;
      OnixPaint.number(
        canvas,
        initial,
        face.dx,
        face.dy + text * .36,
        text,
        ink,
        OnixColors.inkShadow(centre),
      );
      return;
    }
    final side = radius * 1.05;
    canvas
      ..save()
      ..translate(face.dx - side / 2, face.dy - side / 2)
      ..scale(side / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final data in OnixIcons.account) {
      canvas.drawPath(OnixIcons.pathOf(data), stroke);
    }
    canvas.restore();
  }

  static int _byRow(Offset a, Offset b) =>
      a.dy == b.dy ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy);

  @override
  bool shouldRepaint(_RosettePainter old) =>
      old.radius != radius ||
      old.initial != initial ||
      old.full != full ||
      old.dim != dim ||
      old.chasing != chasing ||
      old.centre != centre ||
      old.plate != plate;
}
