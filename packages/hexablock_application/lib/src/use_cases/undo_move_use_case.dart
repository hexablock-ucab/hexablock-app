import '../ports/input/undo_move_use_case.dart';
import '../services/session_manager.dart';

/// Undoes the last move while the active game is playing (FR-37, FR-45,
/// FR-56, FR-66).
class UndoMoveUseCase implements IUndoMoveUseCase {
  /// Creates the use case over [sessions].
  UndoMoveUseCase(SessionManager sessions) : _sessions = sessions;

  final SessionManager _sessions;

  @override
  bool execute() => _sessions.active.undo();
}
