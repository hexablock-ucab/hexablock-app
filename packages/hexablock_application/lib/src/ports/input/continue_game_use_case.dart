import '../../session/start_result.dart';
import '../output/session_listener.dart';

/// Continue the last game played from the home screen (FR-16, FR-19).
abstract interface class IContinueGameUseCase {
  /// Resumes the saved game or restarts the last level played, attaching
  /// [output].
  Future<StartResult> execute(ISessionListener output);
}
