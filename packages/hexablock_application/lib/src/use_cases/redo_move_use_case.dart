import '../ports/input/redo_move_use_case.dart';
import '../services/session_manager.dart';

/// Redoes an undone move while the active game is playing (FR-45).
class RedoMoveUseCase implements IRedoMoveUseCase {
  /// Creates the use case over [sessions].
  RedoMoveUseCase(SessionManager sessions) : _sessions = sessions;

  final SessionManager _sessions;

  @override
  bool execute() => _sessions.active.redo();
}
