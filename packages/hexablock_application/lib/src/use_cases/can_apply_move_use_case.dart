import '../ports/input/can_apply_move_use_case.dart';
import '../services/session_manager.dart';
import '../session/player_intent.dart';

/// Queries the active game session whether [intent] would be accepted, without
/// modifying state or emitting effects (FR-32, FR-41, C-20, C-22).
class CanApplyMoveUseCase implements ICanApplyMoveUseCase {
  /// Creates the use case over [sessions].
  CanApplyMoveUseCase(SessionManager sessions) : _sessions = sessions;

  final SessionManager _sessions;

  @override
  bool execute(PlayerIntent intent) =>
      _sessions.hasActive && _sessions.active.accepts(intent);
}
