/// Leave the active game, saving it when in progress and supported (FR-16).
abstract interface class ILeaveGameUseCase {
  /// Persists or discards saved state as needed and closes the session.
  Future<void> execute();
}
