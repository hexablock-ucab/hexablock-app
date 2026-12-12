/// What the last sync achieved, for the status indicator (FR-12, FR-15,
/// ADR-0009 §1).
enum SyncStatus {
  /// Everything is up to date with the server.
  synced,

  /// Local changes are still waiting to sync.
  pending,

  /// No network connection was available.
  offline,
}
