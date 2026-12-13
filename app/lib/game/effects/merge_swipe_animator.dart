import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/game_feedback.dart';
import '../../rendering/onix/onix_colors.dart';
import '../../theme/onix_motion.dart';
import '../merge_slide.dart';
import '../motion_cue.dart';
import 'effect_animator.dart';

/// Plays a Merge swipe (spec §7.5).
class MergeSwipeAnimator extends EffectAnimator {
  /// The animator of the swipes.
  MergeSwipeAnimator(super.host);

  late final AnimationController _controller = controller();
  MergeSlide? _slide;

  @override
  List<Listenable> get motion => [_controller];

  /// The effect of a move that reaches the target of the game.
  static final String _goalKind = EffectKind.targetReached.id;

  @override
  bool get isSwiping => _slide != null;

  @override
  bool playsSwipe(List<Effect> effects) => MergeSlide.plays(effects);

  @override
  Future<bool> playSwipe(BoardView before, BoardView after) async {
    final slide = MergeSlide(
      before,
      after,
      host.effects,
      reduced: host.reducedMotion,
    );
    host.redraw(() => _slide = slide);
    host.feel(GameMoment.slide);
    await host.play(_controller, slide.duration, slide.cues, _onCue);
    if (!host.isShown || _slide != slide) {
      return false;
    }
    host.redraw(() => _slide = null);
    if (host.gameView?.phase == PhaseKind.lost && !slide.reduced) {
      await host.pause(OnixMotion.mLoseWait);
    }
    return true;
  }

  // Ends the swipe that plays, if any, as if its time had passed: the next one
  // starts at once and no gesture is lost.
  @override
  void finishNow() {
    if (_slide == null) {
      return;
    }
    _controller.value = 1;
    _slide = null;
  }

  @override
  void paint(StageFrame frame) {
    final slide = _slide;
    if (slide != null) {
      frame.drawSwipe(slide.frameAt(slide.duration * _controller.value));
    }
  }

  void _onCue(MotionCue cue) {
    final board = host.board;
    if (board == null || !host.isShown) {
      return;
    }
    final color = host.colorOf(cue.fill);
    final move = host.move;
    switch (cue.kind) {
      case CueKind.tileMerges:
        final great = cue.amount >= MergeSlide.great;
        host.feel(
          great ? GameMoment.greatMerge : GameMoment.merge,
          note: cue.amount,
        );
        if (great) {
          host.sparks(
            host.onLayer(
              board
                  .centreOf(cue.cells.single)
                  .translate(0, -board.cellSize * .2),
            ),
            board.cellSize,
            OnixColors.highlight(color),
          );
        }
      case CueKind.tilesMerged:
        _giveMergedPoints(cue, color, move);
      case CueKind.tileSpawns:
        host.feel(GameMoment.spawn);
      default:
        break;
    }
  }

  /// Floats the value of each merged tile and sends the orb of the greatest
  /// one (spec §7.5).
  void _giveMergedPoints(MotionCue cue, Color color, int move) {
    final board = host.board!;
    final labels = {
      for (final cell in host.gameView?.board.cells ?? <CellView>[])
        _key(cell.position): cell.label,
    };
    for (final cell in cue.cells) {
      host.floatText(
        host.onLayer(board.centreOf(cell).translate(0, -board.cellSize * .9)),
        '+${labels[_key(cell)]}',
        size: 15,
      );
    }
    host.showNotice();
    if (host.effects.any((e) => e.kind == _goalKind)) {
      host.feel(GameMoment.goal);
    }
    host
        .sendOrb(
          board.centreOf(cue.cells.last).translate(0, -board.cellSize * .3),
          color,
          () => host.releaseFigures(move),
          time: OnixMotion.orbMerge,
        )
        .ignore();
  }

  static String _key(List<int> cell) => '${cell[0]},${cell[1]}';

  @override
  void stop() {
    _controller.stop();
    _slide = null;
  }

  @override
  void dispose() => _controller.dispose();
}
