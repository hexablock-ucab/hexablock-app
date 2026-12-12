import '../ports/input/resume_game_use_case.dart';
import '../services/session_manager.dart';

/// Resumes the paused game (FIT-5).
class ResumeGameUseCase implements IResumeGameUseCase {
  /// Creates the use case over [sessions].
  ResumeGameUseCase(SessionManager sessions) : _sessions = sessions;

  final SessionManager _sessions;

  @override
  void execute() => _sessions.active.resume();
}
