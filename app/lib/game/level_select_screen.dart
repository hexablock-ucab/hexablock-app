import 'dart:async';
import 'dart:math' as math;

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/onix/onix_background.dart';
import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';

/// The levels of a level game as a honeycomb of numbered hexagons (mockups
/// 03 and 03b, FR-02, FR-04, LEVEL-1).
class LevelSelectScreen extends StatefulWidget {
  /// Creates the level selector for [gameId] backed by [viewModel].
  const LevelSelectScreen({
    required this.gameId,
    required this.nameKey,
    required this.hintKey,
    required this.viewModel,
    required this.howTo,
    required this.onPlay,
    this.onContinueSaved,
    this.settings,
    super.key,
  });

  /// The id of the game whose levels are listed.
  final String gameId;

  /// How the game is played (FR-17).
  final HowToPlay? howTo;

  /// The translation key of the game's name.
  final String nameKey;

  /// The translation key of the hint card.
  final String hintKey;

  /// The view model loading the levels and progress.
  final LevelSelectViewModel viewModel;

  /// Opens [level] when unlocked.
  final void Function(LevelSummary level) onPlay;

  /// Resumes the saved level in progress (FR-16).
  final VoidCallback? onContinueSaved;

  /// The preferences, for the language picker of how to play.
  final SettingsViewModel? settings;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
    unawaited(widget.viewModel.load(widget.gameId));
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final levels = widget.viewModel.levels;
    final savedLevel = widget.viewModel.savedLevel;
    return OnixScaffold(
      key: ScreenKeys.levelSelect,
      appBar: AppBar(
        title: Text(strings.text(widget.nameKey)),
        actions: [
          if (widget.howTo case final howTo?)
            HowToPlayButton(howTo, settings: widget.settings),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (savedLevel != null && widget.onContinueSaved != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Card(
                  key: ScreenKeys.levelSelectContinueCard,
                  color: colors.primaryContainer,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    enableFeedback: false,
                    onTap: context.tapped(widget.onContinueSaved),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.play_arrow, color: colors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.text('homeContinue'),
                                  style: theme.textTheme.labelLarge,
                                ),
                                Text(
                                  strings.text('levelNumber', {
                                    'level': savedLevel.number,
                                  }),
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: widget.viewModel.isLoading && levels.isEmpty
                  ? const SizedBox.shrink()
                  : LayoutBuilder(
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
                                for (final summary in levels)
                                  _LevelHex(
                                    summary: summary,
                                    size: size,
                                    label: strings.text('levelNumber', {
                                      'level': summary.number,
                                    }),
                                    onTap: () {
                                      if (summary.unlocked) {
                                        widget.onPlay(summary);
                                        return;
                                      }
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                strings.text('levelLocked', {
                                                  'level': summary.number,
                                                  'required': math.max(
                                                    1,
                                                    summary.number - 1,
                                                  ),
                                                }),
                                              ),
                                            ),
                                          );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (widget.hintKey.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  color: colors.surfaceContainerHigh,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      strings.text(widget.hintKey),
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
    required this.summary,
    required this.size,
    required this.label,
    required this.onTap,
  });

  final LevelSummary summary;
  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final unlocked = summary.unlocked;
    final stars = summary.best['stars'] ?? 0;
    return Semantics(
      button: true,
      enabled: unlocked,
      label: label,
      child: SizedBox(
        width: size,
        height: size * 1.1,
        child: Material(
          key: ScreenKeys.level(summary.number),
          color: unlocked ? colors.surfaceContainerHigh : colors.surface,
          shape: _HexBorder(
            BorderSide(
              color: unlocked ? colors.primary : colors.outline,
              width: unlocked ? 2 : 1,
            ),
          ),
          child: InkWell(
            customBorder: const _HexBorder(BorderSide.none),
            enableFeedback: false,
            onTap: context.tapped(onTap),
            child: Center(
              child: unlocked
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${summary.number}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (summary.hasSavedGame)
                          Icon(Icons.bookmark, size: 14, color: colors.primary),
                        if (summary.hasBest && stars > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 1; i <= 3; i++)
                                Icon(
                                  i <= stars ? Icons.star : Icons.star_border,
                                  size: 14,
                                  color: i <= stars
                                      ? colors.primary
                                      : colors.outline,
                                ),
                            ],
                          ),
                      ],
                    )
                  : Icon(Icons.lock, color: colors.onSurfaceVariant),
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
