import '../ports/input/retry_game_use_case.dart';
import '../ports/output/session_listener.dart';
import '../services/game_starter.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';

/// Restarts the active game and level with a new seed (FR-06, FR-07).
class RetryGameUseCase implements IRetryGameUseCase {
  /// Creates the use case.
  RetryGameUseCase(SessionManager sessions, GameStarter starter)
    : _sessions = sessions,
      _starter = starter;

  final SessionManager _sessions;
  final GameStarter _starter;

  @override
  Future<StartResult> execute(ISessionListener output) {
    final active = _sessions.active;
    return _starter.start(active.gameId, active.levelId, output);
  }
}
