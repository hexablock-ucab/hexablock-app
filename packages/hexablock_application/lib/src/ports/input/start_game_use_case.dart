import '../../session/start_result.dart';
import '../output/session_listener.dart';

/// Start a game of any variant (FR-03, FR-19, LEVEL-1).
abstract interface class IStartGameUseCase {
  /// Starts [gameId] at [levelId] (empty for endless) and attaches [output].
  Future<StartResult> execute(
    String gameId,
    String levelId,
    ISessionListener output,
  );
}
