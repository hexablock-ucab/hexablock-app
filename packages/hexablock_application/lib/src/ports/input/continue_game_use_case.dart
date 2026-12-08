import '../../session/start_result.dart';
import '../output/session_listener.dart';

/// Continue one game from the home screen or level select (FR-16, FR-19).
abstract interface class IContinueGameUseCase {
  /// Resumes the saved game of [gameId] or restarts its last level played,
  /// attaching [output]; the answer names the game and level that started.
  Future<StartResult> execute(String gameId, ISessionListener output);
}
