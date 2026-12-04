/// Pause the active game and save it if supported (FR-16, FIT-5, FIT-6).
abstract interface class IPauseGameUseCase {
  /// Pauses the active session and saves state in progress when saveable.
  Future<void> execute();
}
