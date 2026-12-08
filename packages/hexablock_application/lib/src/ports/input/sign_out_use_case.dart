/// Input port: signs out of the current account without deleting local
/// progress (FR-11, FR-15, C-22).
abstract interface class ISignOutUseCase {
  /// Clears the stored session.
  Future<void> execute();
}
