import '../../session/start_result.dart';
import '../output/session_listener.dart';

/// Continues the last game played or a specific variant's saved game
/// (FR-16, FR-19).
abstract interface class IContinueGameUseCase {
  /// Resumes the saved game of [gameId] when non-empty, or resumes/restarts
  /// the last game played when [gameId] is empty, attaching [output].
  Future<StartResult> execute(ISessionListener output, [String gameId = '']);
}
