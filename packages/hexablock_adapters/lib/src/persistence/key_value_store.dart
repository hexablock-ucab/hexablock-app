/// A small key-value store (ADR-0007, ADR-0012, NFR-02).
///
/// An output port declared in layer 3: the preferences plugin implements it
/// in the app, so the repository stays here, in plain Dart.
abstract interface class IKeyValueStore {
  /// Whether [key] holds a value.
  Future<bool> contains(String key);

  /// The value of [key]; only where [contains].
  Future<String> read(String key);

  /// Stores [value] under [key].
  Future<void> write(String key, String value);
}
