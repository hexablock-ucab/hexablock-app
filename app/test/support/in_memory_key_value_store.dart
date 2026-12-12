import 'package:hexablock_adapters/hexablock_adapters.dart';

/// A key-value store in memory, in place of `shared_preferences`.
class InMemoryKeyValueStore implements IKeyValueStore {
  final Map<String, String> _values = {};

  @override
  Future<bool> contains(String key) async => _values.containsKey(key);

  @override
  Future<String> read(String key) async => _values[key]!;

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}
