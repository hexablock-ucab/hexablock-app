import '../../session/sync_status.dart';

/// Input port: downloads updated levels and synchronizes pending player
/// progress with the backend (FR-12, FR-14, FR-15, ADR-0009, C-22).
abstract interface class ISyncWithServerUseCase {
  /// Runs a sync cycle and returns the resulting [SyncStatus].
  ///
  /// When [includeAllGames] is true (such as right after sign-in), every
  /// registered variant is synced even when no local pending mark exists so
  /// remote progress is pulled onto this device.
  Future<SyncStatus> execute({bool includeAllGames = false});
}
