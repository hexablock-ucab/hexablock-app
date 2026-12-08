/// Output port: whether the device currently has network connectivity, and a
/// callback invoked whenever connectivity returns (FR-15, NFR-02, ADR-0009).
abstract interface class IConnectivity {
  /// Whether the device appears to be online right now.
  Future<bool> isOnline();

  /// Registers [action] to run each time network connectivity returns.
  void whenOnline(void Function() action);
}
