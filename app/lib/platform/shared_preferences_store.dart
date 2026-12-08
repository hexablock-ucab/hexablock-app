import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The `shared_preferences` plugin behind the layer-3 port [IKeyValueStore]
/// (ADR-0007, ADR-0012): `containsKey`, `getString` and `setString`, nothing
/// else. A driver of layer 4, like `FlutterAssetReader`.
class SharedPreferencesStore implements IKeyValueStore {
  /// A store over [preferences].
  SharedPreferencesStore(SharedPreferencesAsync preferences)
    : _preferences = preferences;

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> contains(String key) => _preferences.containsKey(key);

  @override
  Future<String> read(String key) async =>
      await _preferences.getString(key) ??
      (throw StateError('"$key" holds no text'));

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}
