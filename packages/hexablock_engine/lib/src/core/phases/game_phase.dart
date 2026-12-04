import '../engine/game_end.dart';
import 'phase_kind.dart';

/// The phase of a game (GoF State; C-19c, C-06, FIT-5, FIT-6).
///
/// Each phase says whether it accepts moves and which phase follows a pause,
/// a resume or an end (docs/domain-model.md §5).
abstract class GamePhase {
  /// Lets the phases be constants.
  const GamePhase();

  /// The name of the phase.
  PhaseKind get kind;

  /// Whether the game accepts moves in this phase.
  bool get acceptsMoves;

  /// Whether the game is over.
  bool get isOver;

  /// The phase after a pause.
  GamePhase paused();

  /// The phase after a resume.
  GamePhase resumed();

  /// The phase after a move whose verdict is [end].
  GamePhase ended(GameEnd end);
}
