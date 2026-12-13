import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/game_feedback.dart';
import '../fit_motion.dart';
import '../motion_cue.dart';
import 'effect_animator.dart';

/// The piece the sheen crosses: its cells and its color.
typedef PlacedSheen = ({List<List<int>> cells, String fill});

/// Plays the sheen of a placed Fit piece and the wave of the completed figure
/// (spec §7.4).
class FitSnapAnimator extends EffectAnimator {
  /// The animator of the Fit snaps.
  FitSnapAnimator(super.host);

  late final AnimationController _sheenController = controller(
    FitMotion.sheenLength,
  );
  late final AnimationController _waveController = controller();
  PlacedSheen? _sheen;
  FitWave? _wave;
  Future<void> _waved = Future.value();

  @override
  List<Listenable> get motion => [_sheenController, _waveController];

  @override
  Future<void> get settled => _waved;

  // Starts them and answers at once: only the result waits for the wave.
  @override
  Future<void> afterDrop(DropShown drop) async {
    final view = host.gameView;
    if (view == null ||
        view.trayUse != TrayUse.pickAndRotate ||
        drop.placed.isEmpty ||
        !host.isShown) {
      return;
    }
    final reduced = host.reducedMotion;
    if (!reduced) {
      host.redraw(() => _sheen = (cells: drop.placed, fill: drop.fill));
      _sheenController.forward(from: 0).whenCompleteOrCancel(() {
        if (host.isShown) {
          host.redraw(() => _sheen = null);
        }
      });
    }
    if (view.phase != PhaseKind.won) {
      return;
    }
    final renderer = host.board;
    if (renderer == null) {
      return;
    }
    final wave = FitWave(
      [
        for (final cell in view.board.cells)
          if (cell.fills.isNotEmpty) cell.position,
      ],
      (cell) => renderer.centreOf(cell).dx,
      reduced: reduced,
    );
    host.redraw(() => _wave = wave);
    _waved = host.play(_waveController, wave.duration, wave.cues, _onCue).then((
      _,
    ) {
      if (host.isShown) {
        host.feel(GameMoment.figureDone);
        host.redraw(() => _wave = null);
      }
    });
  }

  void _onCue(MotionCue cue) {
    if (host.board != null && host.isShown && cue.kind == CueKind.columnRises) {
      host.feel(GameMoment.columnRises, note: cue.step);
    }
  }

  @override
  void paint(StageFrame frame) {
    final sheen = _sheen;
    if (sheen != null) {
      frame.drawSheen((
        cells: sheen.cells,
        fill: sheen.fill,
        progress: FitMotion.sheenAt(
          FitMotion.sheenLength * _sheenController.value,
        ),
      ));
    }
    final wave = _wave;
    if (wave != null) {
      frame.drawWave(wave, wave.duration * _waveController.value);
    }
  }

  @override
  void stop() {
    _sheenController.stop();
    _waveController.stop();
    _sheen = null;
    _wave = null;
    _waved = Future.value();
  }

  @override
  void dispose() {
    _sheenController.dispose();
    _waveController.dispose();
  }
}
