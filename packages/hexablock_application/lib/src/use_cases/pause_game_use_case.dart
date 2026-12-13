import '../ports/input/pause_game_use_case.dart';
import '../services/game_keeper.dart';
import '../services/session_manager.dart';

/// Pauses the active game and, when the player has made a move, remembers it
/// for Continue and saves it if its variant can (FR-16, FR-19, FIT-5, FIT-6). The saved game belongs to whoever opened the game
/// (ADR-0009 §6).
class PauseGameUseCase implements IPauseGameUseCase {
  /// Creates the use case.
  PauseGameUseCase(SessionManager sessions, GameKeeper keeper)
    : _sessions = sessions,
      _keeper = keeper;

  final SessionManager _sessions;
  final GameKeeper _keeper;

  @override
  Future<void> execute() async {
    final active = _sessions.active;
    active.pause();
    if (!active.isOver) {
      await _keeper.keep();
    }
  }
}
