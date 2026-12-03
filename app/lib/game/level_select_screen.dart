import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';

/// The levels of a level game as a honeycomb of numbered hexagons (mockups
/// 03 and 03b, FR-04).
///
/// Every level is open until the progress of E7 records which ones are
/// done; then the screen shows the stars and the locks.
class LevelSelectScreen extends StatelessWidget {
  /// The [levelCount] levels of the game named by [nameKey], with the hint
  /// of [hintKey] and how to play it ([howTo]); [onPlay] opens a level by
  /// its number.
  const LevelSelectScreen({
    required this.nameKey,
    required this.hintKey,
    required this.levelCount,
    required this.howTo,
    required this.onPlay,
    super.key,
  });

  /// How the game is played (FR-17).
  final HowToPlay? howTo;

  /// The translation key of the game's name.
  final String nameKey;

  /// The translation key of the hint card.
  final String hintKey;

  /// How many levels the game has.
  final int levelCount;

  /// Opens the level of that number.
  final void Function(int level) onPlay;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      key: ScreenKeys.levelSelect,
      appBar: AppBar(
        title: Text(strings.text(nameKey)),
        actions: [if (howTo case final howTo?) HowToPlayButton(howTo)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = math.min(
                    104.0,
                    (constraints.maxWidth - 32) / 3.2,
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (var level = 1; level <= levelCount; level++)
                            _LevelHex(
                              level: level,
                              size: size,
                              label: strings.text('levelNumber', {
                                'level': level,
                              }),
                              onTap: () => onPlay(level),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: colors.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    strings.text(hintKey),
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelHex extends StatelessWidget {
  const _LevelHex({
    required this.level,
    required this.size,
    required this.label,
    required this.onTap,
  });

  final int level;
  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: size,
        height: size * 1.1,
        child: Material(
          key: ScreenKeys.level(level),
          color: colors.surfaceContainerHigh,
          shape: _HexBorder(BorderSide(color: colors.primary, width: 2)),
          child: InkWell(
            customBorder: const _HexBorder(BorderSide.none),
            onTap: onTap,
            child: Center(
              child: Text(
                '$level',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pointy hexagon that fills its box.
class _HexBorder extends ShapeBorder {
  const _HexBorder(this.side);

  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.width), textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final path = Path();
    final centre = rect.center;
    final radius = math.min(rect.width / math.sqrt(3), rect.height / 2);
    for (var i = 0; i < 6; i++) {
      final angle = math.pi / 180 * (60 * i - 90);
      final point =
          centre + Offset(radius * math.cos(angle), radius * math.sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) {
      return;
    }
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) => _HexBorder(side.scale(t));
}
