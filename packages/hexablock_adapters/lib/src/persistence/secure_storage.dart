/// Output port declared in layer 3 (ADR-0012): storage protected by the
/// operating system.
///
/// The Flutter secure-storage plugin implements this in layer 4 so layer 3
/// remains pure Dart and testable without Flutter.
abstract interface class ISecureStorage {
  /// Whether [key] holds a value.
  Future<bool> contains(String key);

  /// The text stored under [key]; only where [contains].
  Future<String> read(String key);

  /// Stores [value] under [key].
  Future<void> write(String key, String value);

  /// Removes any value stored under [key].
  Future<void> delete(String key);
}
