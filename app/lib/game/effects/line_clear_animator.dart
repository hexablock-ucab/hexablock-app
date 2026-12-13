import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../platform/game_feedback.dart';
import '../../rendering/onix/onix_colors.dart';
import '../../screen_keys.dart';
import '../../theme/onix_type.dart';
import '../line_clear.dart';
import '../motion_cue.dart';
import '../stack_cascade.dart';
import 'effect_animator.dart';

/// What the label over a clear says: the combo or the streak, and the streak
/// under a combo (empty for none).
typedef ComboLabel = ({String text, String sub});

/// Plays a Lines placement and names the combo and the streak (spec §7.3).
class LineClearAnimator extends EffectAnimator {
  /// The animator of the cleared lines.
  LineClearAnimator(super.host);

  late final AnimationController _controller = controller();
  late final AnimationController _labelController = controller();
  LineClear? _clear;
  ComboLabel? _label;

  @override
  List<Listenable> get motion => [_controller];

  /// The tile color of the orb of a line clear, which may mix several: bone.
  static const String _orbOfLines = 'yellow';

  /// The room over the first line of the combo label.
  static const double _labelRoom = 40;

  @override
  Future<void> afterDrop(DropShown drop) async {
    final before = drop.withPiece;
    if (before == null || !host.isShown) {
      return;
    }
    final clear = LineClear(
      before,
      drop.placed,
      host.effects,
      host.topology,
      reduced: host.reducedMotion,
    );
    if (clear.duration > Duration.zero) {
      host.redraw(() => _clear = clear);
      await host.play(_controller, clear.duration, clear.cues, _onCue);
      if (!host.isShown) {
        return;
      }
      host.redraw(() => _clear = null);
    }
    _showLabel(clear.lines);
  }

  // Shows «Combo ×L» when a move cleared two or more lines, with the streak
  // under it, or the streak alone.
  void _showLabel(int lines) {
    final view = host.gameView;
    if (lines <= 0 || view == null || !host.isShown) {
      return;
    }
    final strings = AppStrings.of(host.screenContext);
    // A streak counts from its second clearing move (spec §6.3).
    final streakText = view.streak < 2
        ? null
        : '${strings.text('hudStreak')} ×${view.streak}';
    final combo = lines >= 2 || streakText != null;
    if (!combo) {
      return;
    }
    host.redraw(() {
      _label = lines >= 2
          ? (
              text: strings.text('labelCombo', {'lines': lines}),
              sub: streakText ?? '',
            )
          : (text: streakText!, sub: '');
    });
    _labelController
      ..duration = LineClear.labelLength
      ..forward(from: 0).whenCompleteOrCancel(() {
        if (host.isShown) {
          host.redraw(() => _label = null);
        }
      });
  }

  LineFrame? get _frame {
    final clear = _clear;
    return clear?.frameAt(clear.duration * _controller.value);
  }

  // The tiles of the placement are drawn apart from the board, as the frame of
  // a cascade.
  @override
  void paint(StageFrame frame) {
    final line = _frame;
    if (line == null) {
      return;
    }
    frame
      ..drawTiles((
        board: line.board,
        flights: const <FlyingTile>[],
        loose: [
          for (final c in line.cells)
            (
              fill: c.fill,
              at: c.at,
              level: 0,
              // The prototype adds the Lines tile at .4 of the flash.
              light: .4 * c.light,
              scale: c.scale,
              opacity: c.opacity,
            ),
        ],
      ))
      ..shakeBy(line.shake);
  }

  void _onCue(MotionCue cue) {
    final board = host.board;
    if (board == null || !host.isShown) {
      return;
    }
    final color = host.colorOf(cue.fill);
    final move = host.move;
    switch (cue.kind) {
      case CueKind.cellLeaves:
        final at = board.centreOf(cue.cells.single);
        host.burst(
          host.onLayer(at),
          color,
          count: 2,
          speed: 70,
          withIvory: false,
        );
      case CueKind.linesGone:
        final at =
            cue.cells.fold(Offset.zero, (sum, c) => sum + board.centreOf(c)) /
            cue.cells.length.toDouble();
        host.floatText(
          host.onLayer(at),
          '+${host.gained}',
          size: 19,
          color: OnixColors.gold,
        );
        host
            .sendOrb(
              at,
              host.colorOf(_orbOfLines),
              () => host.releaseFigures(move),
            )
            .ignore();
      case CueKind.linesStruck:
        final combo = cue.amount >= 2 || host.streak > 1;
        host.feel(combo ? GameMoment.combo : GameMoment.line, note: cue.amount);
      case CueKind.ringLeaves:
        host.feel(GameMoment.ringLeaves, note: cue.step, streak: host.streak);
      default:
        break;
    }
  }

  @override
  Widget? overlay(double labelY) {
    final label = _label;
    if (label == null) {
      return null;
    }
    final reduced = host.reducedMotion;
    return AnimatedBuilder(
      animation: _labelController,
      builder: (context, text) {
        final frame = LineClear.labelAt(
          LineClear.labelLength * _labelController.value,
          reduced: reduced,
        );
        return Positioned(
          left: 0,
          right: 0,
          top: labelY - _labelRoom - frame.rise,
          child: RepaintBoundary(
            child: Opacity(
              opacity: frame.opacity.clamp(0, 1),
              child: Transform.scale(scale: frame.scale, child: text),
            ),
          ),
        );
      },
      child: IgnorePointer(
        child: Baseline(
          baseline: _labelRoom,
          baselineType: TextBaseline.alphabetic,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              key: ScreenKeys.comboLabel,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.text,
                  style: const TextStyle(
                    fontFamily: OnixType.family,
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                    height: 1,
                    letterSpacing: 0,
                    color: OnixColors.ivory,
                    shadows: [
                      Shadow(color: Color(0x80000000), offset: Offset(0, 2)),
                    ],
                  ),
                ),
                if (label.sub.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label.sub,
                      style: const TextStyle(
                        fontFamily: OnixType.family,
                        fontSize: 16,
                        height: 1,
                        letterSpacing: 0,
                        color: OnixColors.gold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void stop() {
    _controller.stop();
    _labelController.stop();
    _clear = null;
    _label = null;
  }

  @override
  void dispose() {
    _controller.dispose();
    _labelController.dispose();
  }
}
