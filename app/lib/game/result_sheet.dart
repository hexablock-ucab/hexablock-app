import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/onix_number.dart';
import '../common/onix/onix_sheet.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';
import 'result_motion.dart';
import 'seen_time.dart';

/// The sheet at the end of a game (spec §6.5, §7.6; FR-06, FR-07, FR-08):
/// what the variant's [ResultSummary] says, the stars earned, the score and
/// what to do next. It never asks which game ended.
class ResultSheet extends StatefulWidget {
  /// The sheet of [summary] and [result], played for [seconds], with the
  /// [best] score known before the game.
  const ResultSheet({
    required this.summary,
    required this.result,
    required this.seconds,
    required this.best,
    required this.leaveKey,
    required this.onStar,
    required this.onNext,
    required this.onRetry,
    required this.onLeave,
    super.key,
  });

  /// What the sheet says.
  final ResultSummary summary;

  /// How the game ended, its stars and whether it is a new best.
  final MoveResult result;

  /// The seconds played.
  final int seconds;

  /// The best score before this game.
  final int best;

  /// The translation key of the button that leaves.
  final String leaveKey;

  /// Tells that an earned star lights, and whether it is the last one.
  final void Function(int star, {required bool last}) onStar;

  /// Plays the next level.
  final VoidCallback onNext;

  /// Plays the same again.
  final VoidCallback onRetry;

  /// Leaves the game.
  final VoidCallback onLeave;

  @override
  State<ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<ResultSheet>
    with SingleTickerProviderStateMixin, SeenTimeTickers {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  ResultMotion? _motion;

  int get _stars => widget.result.stats['stars'] ?? 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motion == null) {
      final motion = ResultMotion(
        _stars,
        reduced: MediaQuery.disableAnimationsOf(context),
      );
      _motion = motion;
      _reveal
        ..duration = motion.duration
        ..addListener(_tellStars)
        ..forward();
    }
  }

  int _lit = 0;

  void _tellStars() {
    final motion = _motion!;
    while (motion.isLit(_lit, motion.duration * _reveal.value)) {
      widget.onStar(_lit, last: _lit == _stars - 1);
      _lit++;
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final summary = widget.summary;
    return Column(
      key: ScreenKeys.resultPanel,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnixSheetHeading(
          strings.text(summary.titleKey),
          lead: strings.text(summary.leadKey, summary.leadArgs),
        ),
        AnimatedBuilder(
          animation: _reveal,
          builder: (context, _) => _revealed(strings, summary.score),
        ),
        _Rows([
          for (final line in summary.lines)
            (strings.text(line.labelKey), _valueOf(line, strings)),
        ]),
        OnixSheetActions(_buttons(strings)),
      ],
    );
  }

  Widget _revealed(AppStrings strings, int? score) {
    final motion = _motion!;
    final at = motion.duration * _reveal.value;
    final colors = DesignColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_stars > 0)
          Semantics(
            label: strings.text('resultStars', {'n': _stars}),
            excludeSemantics: true,
            child: Container(
              height: 52,
              margin: const EdgeInsets.only(top: 14, bottom: 4),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  for (var i = 0; i < 3; i++)
                    _Star(
                      key: ScreenKeys.resultStar(i),
                      lit: motion.isLit(i, at),
                      scale: motion.scaleOf(i, at),
                      spark: motion.sparkOf(i, at),
                    ),
                ],
              ),
            ),
          ),
        if (score != null) ...[
          const SizedBox(height: 2),
          Text(
            onixNumber(motion.countOf(score, at)),
            key: ScreenKeys.resultScore,
            style: OnixType.resultPoints.copyWith(color: colors.color('text')),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Text(
                strings.text('resultPoints'),
                style: OnixType.label.copyWith(
                  fontSize: 13,
                  height: 1.45,
                  color: colors.color('text-muted'),
                ),
              ),
              if (widget.result.isNewBest && widget.result.end == GameEnd.lost)
                _Badge(strings.text('overNewBest')),
            ],
          ),
        ],
      ],
    );
  }

  List<List<Widget>> _buttons(AppStrings strings) {
    final hasNext = widget.result.hasNextLevel;
    OnixButton retry(OnixButtonKind kind) => OnixButton(
      key: ScreenKeys.retryLevel,
      label: strings.text(widget.summary.retryKey),
      kind: kind,
      onPressed: widget.onRetry,
    );
    final leave = OnixButton(
      key: ScreenKeys.resultLeave,
      label: strings.text(widget.leaveKey),
      kind: OnixButtonKind.secondary,
      onPressed: widget.onLeave,
    );
    return hasNext
        ? [
            [
              OnixButton(
                key: ScreenKeys.nextLevel,
                label: strings.text('actionNextLevel'),
                onPressed: widget.onNext,
              ),
            ],
            [retry(OnixButtonKind.secondary), leave],
          ]
        : [
            [retry(OnixButtonKind.primary)],
            [leave],
          ];
  }

  String _valueOf(StatLine line, AppStrings strings) {
    final number = int.tryParse(line.value);
    final value = switch (line.shape) {
      FigureShape.goal => '${line.value} / ${line.total}',
      FigureShape.clock => onixTime(widget.seconds),
      FigureShape.best => onixNumber(math.max(widget.best, number ?? 0)),
      _ => number == null ? line.value : onixNumber(number),
    };
    final note = line.noteKey.isEmpty
        ? ''
        : strings.text(line.noteKey, line.noteArgs);
    return [value, note].where((part) => part.isNotEmpty).join(' · ');
  }
}

/// The rows of the sheet (the prototype's `.kv`): labels muted at the left,
/// values at the right, a hairline above.
class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.color('line'))),
      ),
      child: Column(
        spacing: 6,
        children: [
          for (final (label, value) in rows)
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: OnixType.body.copyWith(
                      color: colors.color('text-muted'),
                    ),
                  ),
                ),
                Text(
                  value,
                  style: OnixType.body.copyWith(
                    color: colors.color('text'),
                    fontWeight: FontWeight.w600,
                    fontFeatures: OnixType.tabular,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
      decoration: BoxDecoration(
        color: colors.color('star'),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: OnixType.label.copyWith(
          fontWeight: FontWeight.w600,
          color: colors.color('text-on-accent'),
        ),
      ),
    );
  }
}

/// A star of 46 with the sparks it throws when it lights.
class _Star extends StatelessWidget {
  const _Star({
    required this.lit,
    required this.scale,
    required this.spark,
    super.key,
  });

  final bool lit;
  final double scale;
  final double spark;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final gold = colors.color('star');
    return CustomPaint(
      foregroundPainter: _SparkPainter(spark, gold),
      child: Transform.scale(
        scale: scale,
        child: StrokeIcon(
          OnixIcons.star,
          size: 46,
          strokeWidth: 1.4,
          color: lit ? gold : colors.color('text-disabled'),
          fill: lit ? gold : null,
        ),
      ),
    );
  }
}

/// The six gold sparks of a star (the prototype's `sparksAt`): lines of 1.6
/// that leave the centre in a fan at 110 px/s, fall and fade.
class _SparkPainter extends CustomPainter {
  _SparkPainter(this.progress, this.color);

  final double progress;
  final Color color;

  static const double _speed = 110;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) {
      return;
    }
    final seconds = progress * OnixMotion.starSpark.inMicroseconds / 1000000;
    final paint = Paint()
      ..color = color.withValues(alpha: 1 - progress)
      ..strokeWidth = 1.6;
    final centre = size.center(Offset.zero);
    for (var i = 0; i < ResultMotion.sparks; i++) {
      final velocity = Offset.fromDirection(
        -math.pi / 2 + i * 2 * math.pi / ResultMotion.sparks,
        _speed,
      );
      final at =
          centre +
          velocity * seconds +
          Offset(0, OnixMotion.gravity * seconds * seconds);
      canvas.drawLine(at, at - velocity * .04, paint);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.progress != progress || old.color != color;
}
