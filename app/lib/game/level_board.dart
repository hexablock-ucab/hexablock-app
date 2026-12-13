import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../rendering/onix/board_plate_painter.dart';
import '../rendering/onix/hex_geometry.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import 'level_board_layout.dart';
import 'level_cell.dart';
import 'level_tile_look.dart';

/// The levels as the cells of one board (spec §6.7): the selected tile rises
/// over an ivory silhouette, and the board scrolls when it does not fit.
class LevelBoard extends StatelessWidget {
  /// The board of [levels] with [selected] marked; [onTap] takes the player's
  /// taps.
  const LevelBoard({
    required this.levels,
    required this.selected,
    required this.look,
    required this.onTap,
    this.refusesLocked = true,
    super.key,
  });

  /// The levels, in number order.
  final List<LevelSummary> levels;

  /// The number of the selected level.
  final int selected;

  /// How the game draws its tiles.
  final ILevelTileLook look;

  /// What a tap on a level does.
  final void Function(LevelSummary level) onTap;

  /// Whether a locked level cannot be taken: it shakes and says what unlocks
  /// it. The ranking picker shows the locks but takes any level.
  final bool refusesLocked;

  // The color of each difficulty from 1 to 5 (LEVEL-2), and of a level not
  // completed yet.
  static const List<String> _tiers = [
    'tile-green',
    'tile-cyan',
    'tile-violet',
    'tile-orange',
    'tile-red',
  ];
  static const String _fresh = 'tile-yellow';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final board = LevelBoardLayout(
        levels.length,
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        squash: look.squash,
        headroom: look.headroom,
      );
      final colors = DesignColors.of(context);
      final cellHeight = 1.5 * board.radius * look.squash;
      final current = levels.indexWhere((level) => level.number == selected);
      return SingleChildScrollView(
        child: SizedBox.fromSize(
          size: board.size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _LevelPlatePainter(
                      (
                        plate: colors.color('plate'),
                        sideLeft: colors.color('plate-side-left'),
                        sideRight: colors.color('plate-side-right'),
                        well: colors.color(look.stacks ? 'well' : 'cell-empty'),
                      ),
                      board,
                      look,
                      current < 0 ? null : board.centres[current],
                      dim: current >= 0 && !levels[current].unlocked,
                    ),
                  ),
                ),
              ),
              for (final (i, level) in levels.indexed)
                Positioned(
                  left: board.centres[i].dx - board.cellWidth / 2,
                  top: board.centres[i].dy - cellHeight / 2,
                  width: board.cellWidth,
                  height: cellHeight,
                  child: _LevelButton(
                    level: level,
                    order: i,
                    radius: board.radius,
                    look: look,
                    selected: level.number == selected,
                    color: colors.color(
                      level.hasBest
                          ? _tiers[(level.difficulty - 1).clamp(0, 4)]
                          : _fresh,
                    ),
                    refuses: refusesLocked && !level.unlocked,
                    onTap: () => onTap(level),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _LevelButton extends StatefulWidget {
  const _LevelButton({
    required this.level,
    required this.order,
    required this.radius,
    required this.look,
    required this.selected,
    required this.color,
    required this.refuses,
    required this.onTap,
  });

  final bool refuses;
  final LevelSummary level;
  final int order;
  final double radius;
  final ILevelTileLook look;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_LevelButton> createState() => _LevelButtonState();
}

class _LevelButtonState extends State<_LevelButton> {
  int _refusals = 0;

  void _tap() {
    if (widget.refuses) {
      setState(() => _refusals++);
    }
    widget.onTap();
  }

  String _label(AppStrings strings) {
    final level = widget.level;
    if (widget.refuses) {
      return strings.text('levelLocked', {
        'level': level.number,
        'required': math.max(1, level.number - 1),
      });
    }
    return [
      strings.text('levelNumber', {'level': level.number}),
      level.hasBest
          ? strings.text('starsOf', {'n': level.best['stars'] ?? 0})
          : strings.text('levelNoBest'),
      if (level.hasSavedGame) strings.text('savedGameBadge'),
    ].join('. ');
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    final still = MediaQuery.disableAnimationsOf(context);
    final press = context.tapped(_tap);
    final entrance = OnixMotion.tileIn + OnixMotion.levelStagger * widget.order;
    Widget tile = TweenAnimationBuilder<double>(
      tween: Tween(end: widget.selected && level.unlocked ? 1 : 0),
      duration: OnixMotion.levelLift,
      curve: OnixMotion.easeOutCubic,
      builder: (context, lifted, child) => Transform.translate(
        offset: Offset(0, -OnixMotion.levelLiftY * lifted),
        child: child,
      ),
      child: CustomPaint(
        size: Size.infinite,
        painter: LevelCellPainter(
          look: widget.look,
          radius: widget.radius,
          number: level.number,
          color: widget.color,
          locked: !level.unlocked,
          stars: level.hasBest ? level.best['stars'] ?? 0 : 0,
          saved: level.hasSavedGame,
        ),
      ),
    );
    if (!still) {
      tile = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: entrance,
        curve: Interval(
          OnixMotion.levelStagger.inMicroseconds *
              widget.order /
              entrance.inMicroseconds,
          1,
          curve: OnixMotion.easeOutBack,
        ),
        builder: (context, t, child) => Transform.scale(
          scale: t,
          alignment: const Alignment(0, .2),
          child: child,
        ),
        child: tile,
      );
    }
    if (_refusals > 0 && !still) {
      tile = TweenAnimationBuilder<double>(
        key: ValueKey(_refusals),
        tween: Tween(begin: 0, end: 1),
        duration: OnixMotion.shake,
        builder: (context, t, child) => Transform.translate(
          offset: Offset(-math.sin(t * 2 * math.pi) * OnixMotion.shakeAmp, 0),
          child: child,
        ),
        child: tile,
      );
    }
    return Semantics(
      button: true,
      selected: widget.selected,
      label: _label(AppStrings.of(context)),
      excludeSemantics: true,
      onTap: press,
      child: GestureDetector(
        key: ScreenKeys.level(level.number),
        behavior: HitTestBehavior.opaque,
        onTap: press,
        child: tile,
      ),
    );
  }
}

// The plate under every level and the silhouette of the selected one.
class _LevelPlatePainter extends CustomPainter {
  _LevelPlatePainter(
    this.colors,
    this.board,
    this.look,
    this.selected, {
    required this.dim,
  });

  final PlateColors colors;
  final LevelBoardLayout board;
  final ILevelTileLook look;
  final Offset? selected;
  final bool dim;

  static const Color _ivory = Color(0xFFF3EEE4);

  @override
  void paint(Canvas canvas, Size size) {
    BoardPlatePainter(
      colors,
      stacks: look.stacks,
    ).paint(canvas, board.centres, board.radius, look.squash);
    final at = selected;
    if (at == null) {
      return;
    }
    final ring = HexGeometry.polygon(
      HexGeometry.shape(
        at,
        board.radius * .985,
        look.squash,
        board.radius * .13,
      ),
    );
    final strength = dim ? .45 : 1.0;
    canvas
      ..drawPath(
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = _ivory.withValues(alpha: .3 * strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6),
      )
      ..drawPath(
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _ivory.withValues(alpha: strength),
      );
  }

  @override
  bool shouldRepaint(_LevelPlatePainter old) =>
      old.selected != selected ||
      old.dim != dim ||
      old.look != look ||
      old.board.size != board.size ||
      old.board.centres.length != board.centres.length;
}
