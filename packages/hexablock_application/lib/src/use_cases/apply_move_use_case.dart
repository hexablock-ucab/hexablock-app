import '../ports/input/apply_move_use_case.dart';
import '../services/game_closing.dart';
import '../services/session_manager.dart';
import '../session/move_result.dart';
import '../session/player_intent.dart';

/// Submits a move to the active session and closes the game when it ends
/// (assignment §3.4, §3.5; FR-06, FR-08, FR-16, LEVEL-1, RANK-1).
class ApplyMoveUseCase implements IApplyMoveUseCase {
  /// Creates the use case.
  ApplyMoveUseCase(SessionManager sessions, GameClosing closing)
    : _sessions = sessions,
      _closing = closing;

  final SessionManager _sessions;
  final GameClosing _closing;

  @override
  Future<MoveResult> execute(PlayerIntent intent) async {
    final session = _sessions.active;
    session.submit(intent);
    return session.isOver ? _closing.close(session) : MoveResult.ongoing();
  }
}
