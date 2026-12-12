import '../ports/input/leave_game_use_case.dart';
import '../ports/output/saved_game_repository.dart';
import '../services/session_manager.dart';

/// Leaves the active game: saves it when in progress and saveable, discards
/// any saved state when the game is over, and closes the session (FR-16).
/// The saved game belongs to whoever opened the game (ADR-0009 §6).
class LeaveGameUseCase implements ILeaveGameUseCase {
  /// Creates the use case.
  LeaveGameUseCase(SessionManager sessions, ISavedGameRepository savedGames)
    : _sessions = sessions,
      _savedGames = savedGames;

  final SessionManager _sessions;
  final ISavedGameRepository _savedGames;

  @override
  Future<void> execute() async {
    if (!_sessions.hasActive) {
      return;
    }
    final active = _sessions.active;
    if (active.isOver) {
      await _savedGames.discard(_sessions.owner, active.gameId);
    } else if (active.canBeSaved) {
      await _savedGames.save(_sessions.owner, active.save());
    }
    _sessions.close();
  }
}
