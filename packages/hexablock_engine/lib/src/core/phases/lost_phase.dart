import '../engine/game_end.dart';
import 'game_phase.dart';
import 'phase_kind.dart';

/// Terminal: the game is over without a win (GoF State: concrete state;
/// FR-07, FR-35, FR-54, MERGE-1). In the endless games it is the end whose
/// result is the score. Accepts nothing; every transition leaves it as it is.
class LostPhase extends GamePhase {
  /// Creates the phase.
  const LostPhase();

  @override
  PhaseKind get kind => PhaseKind.lost;

  @override
  bool get acceptsMoves => false;

  @override
  bool get isOver => true;

  @override
  GamePhase paused() => this;

  @override
  GamePhase resumed() => this;

  @override
  GamePhase ended(GameEnd end) => this;
}
