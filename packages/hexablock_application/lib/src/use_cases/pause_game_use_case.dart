import '../ports/input/pause_game_use_case.dart';
import '../ports/output/saved_game_repository.dart';
import '../services/session_manager.dart';

/// Pauses the active game and saves it when in progress and saveable (FR-16,
/// FIT-5, FIT-6). The saved game belongs to whoever opened the game
/// (ADR-0009 §6).
class PauseGameUseCase implements IPauseGameUseCase {
  /// Creates the use case.
  PauseGameUseCase(SessionManager sessions, ISavedGameRepository savedGames)
    : _sessions = sessions,
      _savedGames = savedGames;

  final SessionManager _sessions;
  final ISavedGameRepository _savedGames;

  @override
  Future<void> execute() async {
    final active = _sessions.active;
    active.pause();
    if (!active.isOver && active.canBeSaved) {
      await _savedGames.save(_sessions.owner, active.save());
    }
  }
}
