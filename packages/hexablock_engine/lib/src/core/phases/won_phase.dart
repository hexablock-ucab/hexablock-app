import '../engine/game_end.dart';
import 'game_phase.dart';
import 'phase_kind.dart';

/// Terminal: the player won (GoF State: concrete state; FR-06, FR-43,
/// FR-54). Accepts nothing; every transition leaves it as it is.
class WonPhase extends GamePhase {
  /// Creates the phase.
  const WonPhase();

  @override
  PhaseKind get kind => PhaseKind.won;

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
