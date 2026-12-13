import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/onix_number.dart';
import '../common/onix/rolling_figure.dart';
import '../common/onix/sync_icon.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';

/// The game bar of 52 (spec §6.3, §2.4): back to home, the game name and
/// its subtitle, the sync icon, undo and redo where the game offers them,
/// and pause. A button that cannot run now shows at .32 and takes no touch.
class GameBar extends StatelessWidget {
  /// The bar of the game [name] with [subtitle].
  const GameBar({
    required this.name,
    required this.subtitle,
    required this.sync,
    required this.offersUndo,
    required this.offersRedo,
    required this.onBack,
    required this.onUndo,
    required this.onRedo,
    required this.onPause,
    super.key,
  });

  /// The game name, already translated.
  final String name;

  /// «Nivel N» or «Partida libre», already translated.
  final String subtitle;

  /// What the sync icon shows; nothing for a guest.
  final SyncLook sync;

  /// Whether the game offers undo at all.
  final bool offersUndo;

  /// Whether the game offers redo at all.
  final bool offersRedo;

  /// Leaves to home; the game saves itself (FR-16).
  final VoidCallback onBack;

  /// Undoes a move; null while there is none.
  final VoidCallback? onUndo;

  /// Redoes a move; null while there is none.
  final VoidCallback? onRedo;

  /// Opens the pause sheet; null while the game is not running.
  final VoidCallback? onPause;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
      child: SizedBox(
        key: ScreenKeys.hudBar,
        height: 52,
        child: Row(
          children: [
            OnixIconButton(
              key: ScreenKeys.backHome,
              label: strings.text('hudBackHome'),
              onPressed: onBack,
              icon: const StrokeIcon(OnixIcons.back),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OnixType.barTitle.copyWith(
                          color: colors.color('text'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        subtitle,
                        key: ScreenKeys.hudSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OnixType.subtitle.copyWith(color: muted),
                      ),
                    ),
                    if (sync != SyncLook.guest) ...[
                      const SizedBox(width: 8),
                      Semantics(
                        key: ScreenKeys.hudSync,
                        label: strings.text(switch (sync) {
                          SyncLook.syncing => 'hudSyncing',
                          SyncLook.synced => 'hudSyncOk',
                          _ => 'hudSyncOffline',
                        }),
                        image: true,
                        child: SyncIcon(sync, color: muted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (offersUndo)
              OnixIconButton(
                key: ScreenKeys.undoButton,
                label: strings.text('actionUndo'),
                sounds: false,
                onPressed: onUndo,
                icon: const StrokeIcon(OnixIcons.undo),
              ),
            if (offersRedo)
              OnixIconButton(
                key: ScreenKeys.redoButton,
                label: strings.text('actionRedo'),
                sounds: false,
                onPressed: onRedo,
                icon: const StrokeIcon(OnixIcons.redo),
              ),
            OnixIconButton(
              key: ScreenKeys.pauseButton,
              label: strings.text('actionPause'),
              onPressed: onPause,
              icon: const StrokeIcon(OnixIcons.pause),
            ),
          ],
        ),
      ),
    );
  }
}

/// The row of figures of 66 (spec §6.3, §2.4): equal columns 8 apart, each
/// with its label (12, muted), its value (22/600, tabular) and what its
/// shape adds: a note, the goal segments, or the stars still in play. The
/// presenter of the game declares the columns; the screen never asks which
/// game it shows (C-20).
class FiguresRow extends StatelessWidget {
  /// The row of [figures], with the clock at [seconds] and the stored
  /// [best] score of the game.
  const FiguresRow({
    required this.figures,
    required this.seconds,
    required this.best,
    this.rollTime = OnixMotion.roll,
    this.valueKeys = const {},
    super.key,
  });

  /// The figures the presenter declared, left to right.
  final List<StatLine> figures;

  /// The time played, as the screen counts it.
  final int seconds;

  /// The best score stored for this game.
  final int best;

  /// How long the score counts up to a new value.
  final Duration rollTime;

  /// A key for the value of the figures of some shapes, so the orbs find
  /// where they go.
  final Map<FigureShape, Key> valueKeys;

  @override
  Widget build(BuildContext context) => Padding(
    key: ScreenKeys.hudFigures,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
    child: SizedBox(
      height: 62,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < figures.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _Figure(
                figures[i],
                seconds: seconds,
                best: best,
                rollTime: rollTime,
                valueKey: valueKeys[figures[i].shape],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Figure extends StatelessWidget {
  const _Figure(
    this.figure, {
    required this.seconds,
    required this.best,
    required this.rollTime,
    required this.valueKey,
  });

  final StatLine figure;
  final int seconds;
  final int best;
  final Duration rollTime;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final label = OnixType.label.copyWith(color: muted);
    final value = OnixType.hudFigure.copyWith(color: colors.color('text'));
    final note = figure.noteKey.isEmpty
        ? ''
        : strings.text(figure.noteKey, figure.noteArgs);
    return Padding(
      key: ScreenKeys.hudFigure(figure.labelKey),
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.text(figure.labelKey),
            maxLines: 1,
            overflow: TextOverflow.clip,
            softWrap: false,
            style: label,
          ),
          ..._body(strings, colors, value, label),
          if (note.isNotEmpty)
            Text.rich(
              starredText(note, muted),
              maxLines: 1,
              overflow: TextOverflow.clip,
              softWrap: false,
              style: label.copyWith(fontFeatures: OnixType.tabular),
            ),
        ],
      ),
    );
  }

  List<Widget> _body(
    AppStrings strings,
    DesignColors colors,
    TextStyle value,
    TextStyle label,
  ) {
    switch (figure.shape) {
      case FigureShape.stars:
        final lost = figure.clockLimit > 0 && seconds > figure.clockLimit;
        final inPlay = math.max(
          1,
          (int.tryParse(figure.value) ?? 0) - (lost ? 1 : 0),
        );
        return [
          SizedBox(
            height: 26,
            child: Semantics(
              label: strings.text('hudStarsInPlay', {'n': inPlay}),
              excludeSemantics: true,
              child: Align(
                alignment: Alignment.centerLeft,
                child: OnixStars(inPlay),
              ),
            ),
          ),
        ];
      case FigureShape.goal:
        final done = int.tryParse(figure.value) ?? 0;
        return [
          Punch(
            key: valueKey,
            trigger: done,
            child: _Value(
              TextSpan(
                text: figure.value,
                children: [
                  TextSpan(
                    text: ' / ${figure.total}',
                    style: value.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: colors.color('text-muted'),
                    ),
                  ),
                ],
              ),
              value,
            ),
          ),
          _Segments(done: done, goal: figure.total),
        ];
      case FigureShape.clock:
        return [_Value(TextSpan(text: onixTime(seconds)), value)];
      case FigureShape.best:
        final score = int.tryParse(figure.value) ?? 0;
        return [
          _Value(TextSpan(text: onixNumber(math.max(best, score))), value),
        ];
      case FigureShape.score:
        return [
          RollingFigure(
            int.tryParse(figure.value) ?? 0,
            key: valueKey,
            style: value,
            time: rollTime,
          ),
        ];
      case FigureShape.plain:
        final number = int.tryParse(figure.value);
        return [
          _Value(
            TextSpan(text: number == null ? figure.value : onixNumber(number)),
            value,
          ),
        ];
    }
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text, this.style);

  final TextSpan text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text.rich(
    text,
    maxLines: 1,
    overflow: TextOverflow.clip,
    softWrap: false,
    style: style,
  );
}

/// The goal bar (spec §2.4): 72 × 3, one segment per block of the goal, 3
/// apart with radius 2; gold once removed.
class _Segments extends StatelessWidget {
  const _Segments({required this.done, required this.goal});

  final int done;
  final int goal;

  static const int _most = 6;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    // One segment per block up to [_most]; a larger goal fills the same
    // segments in proportion, so the bar keeps its 72 wide.
    final count = goal.clamp(1, _most);
    final filled = goal <= _most ? done : done * count ~/ goal;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 1),
      child: SizedBox(
        width: 72,
        height: 3,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 3),
              Expanded(
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : OnixMotion.hudStar,
                  decoration: BoxDecoration(
                    color: i < filled
                        ? colors.color('star')
                        : colors.color('line-strong'),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
