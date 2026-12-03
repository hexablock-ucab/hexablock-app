import '../engine/game_end.dart';
import 'game_phase.dart';
import 'lost_phase.dart';
import 'paused_phase.dart';
import 'phase_kind.dart';
import 'won_phase.dart';

/// The game accepts moves (GoF State: concrete state; C-19c, FR-03).
///
/// paused → Paused; ended(won) → Won; ended(lost) → Lost; ended(ongoing)
/// and resumed → itself.
class PlayingPhase extends GamePhase {
  /// Creates the phase.
  const PlayingPhase();

  @override
  PhaseKind get kind => PhaseKind.playing;

  @override
  bool get acceptsMoves => true;

  @override
  bool get isOver => false;

  @override
  GamePhase paused() => const PausedPhase();

  @override
  GamePhase resumed() => this;

  @override
  GamePhase ended(GameEnd end) => switch (end) {
    GameEnd.ongoing => this,
    GameEnd.won => const WonPhase(),
    GameEnd.lost => const LostPhase(),
  };
}
