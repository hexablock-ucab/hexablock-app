import '../ports/output/saved_game_repository.dart';
import 'session_manager.dart';

/// Keeps the active game for later: remembers it for Continue and saves it if
/// its variant can, once the player has made a move (FR-16, FR-19). The saved
/// game belongs to whoever opened the game (ADR-0009 §6).
class GameKeeper {
  /// Creates the service.
  GameKeeper(SessionManager sessions, ISavedGameRepository savedGames)
    : _sessions = sessions,
      _savedGames = savedGames;

  final SessionManager _sessions;
  final ISavedGameRepository _savedGames;

  /// Keeps the active game, if there is anything to keep.
  Future<void> keep() async {
    if (!_sessions.hasProgress) {
      return;
    }
    final active = _sessions.active;
    await _savedGames.rememberLastPlayed(_sessions.owner, (
      gameId: active.gameId,
      levelId: active.levelId,
    ));
    if (active.canBeSaved) {
      await _savedGames.save(_sessions.owner, active.save());
    }
  }
}
