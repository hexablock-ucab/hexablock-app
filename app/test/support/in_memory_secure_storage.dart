import 'package:hexablock_adapters/hexablock_adapters.dart';

/// In-memory [ISecureStorage] double for widget tests.
class InMemorySecureStorage implements ISecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<bool> contains(String key) async => _values.containsKey(key);

  @override
  Future<String> read(String key) async =>
      _values[key] ?? (throw StateError('missing key $key'));

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
