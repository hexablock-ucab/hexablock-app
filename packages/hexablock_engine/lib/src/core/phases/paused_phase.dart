import '../engine/game_end.dart';
import 'game_phase.dart';
import 'phase_kind.dart';
import 'playing_phase.dart';

/// The game is paused and accepts no moves; only resumed leaves it (→
/// Playing) (GoF State: concrete state; FIT-5, FIT-6).
class PausedPhase extends GamePhase {
  /// Creates the phase.
  const PausedPhase();

  @override
  PhaseKind get kind => PhaseKind.paused;

  @override
  bool get acceptsMoves => false;

  @override
  bool get isOver => false;

  @override
  GamePhase paused() => this;

  @override
  GamePhase resumed() => const PlayingPhase();

  @override
  GamePhase ended(GameEnd end) => this;
}
