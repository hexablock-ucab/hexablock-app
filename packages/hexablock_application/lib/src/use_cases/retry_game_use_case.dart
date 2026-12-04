import '../ports/input/retry_game_use_case.dart';
import '../ports/input/start_game_use_case.dart';
import '../ports/output/session_listener.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';

/// Restarts the active game and level with a new seed (FR-06, FR-07).
class RetryGameUseCase implements IRetryGameUseCase {
  /// Creates the use case.
  RetryGameUseCase(SessionManager sessions, IStartGameUseCase startGame)
    : _sessions = sessions,
      _startGame = startGame;

  final SessionManager _sessions;
  final IStartGameUseCase _startGame;

  @override
  Future<StartResult> execute(ISessionListener output) {
    final active = _sessions.active;
    return _startGame.execute(active.gameId, active.levelId, output);
  }
}
