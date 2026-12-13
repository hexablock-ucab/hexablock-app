import 'package:material_ui/material_ui.dart';

import '../../platform/game_feedback.dart';
import '../motion_cue.dart';
import '../stack_cascade.dart';
import 'effect_animator.dart';

/// Plays the stack cascade of a drop (spec §7.2).
class StackCascadeAnimator extends EffectAnimator {
  /// The animator of the cascades.
  StackCascadeAnimator(super.host);

  late final AnimationController _controller = controller();
  StackCascade? _cascade;

  @override
  List<Listenable> get motion => [_controller];

  @override
  Future<void> afterDrop(DropShown drop) async {
    final before = drop.before;
    final effects = host.effects;
    if (before == null || !host.isShown || !StackCascade.plays(effects)) {
      return;
    }
    final cascade = StackCascade(before, effects, reduced: host.reducedMotion);
    host.redraw(() => _cascade = cascade);
    await host.play(_controller, cascade.duration, cascade.cues, _onCue);
    if (host.isShown) {
      host.redraw(() => _cascade = null);
    }
  }

  @override
  void paint(StageFrame frame) {
    final cascade = _cascade;
    if (cascade != null) {
      frame.drawTiles(cascade.frameAt(cascade.duration * _controller.value));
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
      case CueKind.tileLeaves:
        final at = board.stackTileCentre(cue.cells.single, cue.level);
        host.burst(host.onLayer(at), color);
        host.feel(GameMoment.tileLeaves, step: cue.step, note: cue.step);
      case CueKind.blockGone:
        host.feel(GameMoment.blockGone);
        // Each block takes its share of the points of the move.
        final removed = host.effects
            .where((effect) => effect.kind == StackCascade.removalKind)
            .fold(0, (sum, effect) => sum + effect.amount);
        final points = host.gained * cue.amount ~/ removed;
        final at = board.stackTileCentre(cue.cells.single, cue.level);
        host.floatText(host.onLayer(at.translate(0, -8)), '+$points');
        host.waitFor(
          host.sendOrb(
            at,
            color,
            () => host.addToFigures(move, points: points, goals: 1),
          ),
        );
      case CueKind.tileLands:
        // The first tiles of a stack share the lowest note.
        host.feel(GameMoment.tileLands, step: cue.step, note: cue.level - 3);
      default:
        break;
    }
  }

  @override
  void stop() {
    _controller.stop();
    _cascade = null;
  }

  @override
  void dispose() => _controller.dispose();
}
