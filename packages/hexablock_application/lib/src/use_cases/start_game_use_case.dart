import '../ports/input/start_game_use_case.dart';
import '../ports/output/session_listener.dart';
import '../services/game_starter.dart';
import '../session/start_result.dart';

/// Starts a new game the player asked for (FR-03).
class StartGameUseCase implements IStartGameUseCase {
  /// Creates the use case.
  StartGameUseCase(GameStarter starter) : _starter = starter;

  final GameStarter _starter;

  @override
  Future<StartResult> execute(
    String gameId,
    String levelId,
    ISessionListener output,
  ) => _starter.start(gameId, levelId, output);
}
