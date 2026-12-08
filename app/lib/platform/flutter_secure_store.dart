import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';

/// The `flutter_secure_storage` plugin behind the layer-3 port
/// [ISecureStorage] (ADR-0007, ADR-0012): a thin driver of layer 4.
class FlutterSecureStore implements ISecureStorage {
  /// A secure store over [storage].
  FlutterSecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<bool> contains(String key) => _storage.containsKey(key: key);

  @override
  Future<String> read(String key) async =>
      await _storage.read(key: key) ??
      (throw StateError('"$key" holds no secure value'));

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
