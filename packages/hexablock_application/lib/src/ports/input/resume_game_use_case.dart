/// Resume the paused game (FIT-5).
abstract interface class IResumeGameUseCase {
  /// Resumes the active session if paused.
  void execute();
}
