/// Output port of the synchronization (GoF Observer; FR-12).
///
/// Whatever shows the progress of the player implements it to read it again.
abstract interface class ISyncListener {
  /// A sync has ended; it may have brought progress, even when it failed
  /// part way.
  void onSyncEnded();
}
