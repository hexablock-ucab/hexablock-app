import 'package:hexablock_application/hexablock_application.dart';

import 'key_value_store.dart';

/// The repository of the preferences (ADR-0007, ADR-0012): it maps
/// [Preferences] to keys of an [IKeyValueStore] and back.
class KeyValuePreferencesRepository implements IPreferencesRepository {
  /// A repository over [store].
  KeyValuePreferencesRepository(IKeyValueStore store) : _store = store;

  final IKeyValueStore _store;

  static const String _music = 'preferences.music';
  static const String _effects = 'preferences.effects';
  static const String _language = 'preferences.language';
  static const String _theme = 'preferences.theme';
  static const String _symbols = 'preferences.tileSymbols';
  static const String _howToSeen = 'preferences.howToSeen';
  static const String _haptics = 'preferences.haptics';

  @override
  Future<bool> hasStored() => _store.contains(_language);

  @override
  Future<Preferences> load() async => Preferences(
    await _flag(_music, true),
    await _flag(_effects, true),
    _byName(Language.values, await _text(_language), Language.es),
    _byName(ThemeChoice.values, await _text(_theme), ThemeChoice.system),
    await _flag(_symbols, false),
    _gameIds(await _text(_howToSeen)),
    await _flag(_haptics, true),
  );

  @override
  Future<void> save(Preferences preferences) async {
    await _store.write(_music, '${preferences.musicOn}');
    await _store.write(_effects, '${preferences.effectsOn}');
    await _store.write(_haptics, '${preferences.hapticsOn}');
    await _store.write(_language, preferences.language.name);
    await _store.write(_theme, preferences.theme.name);
    await _store.write(_symbols, '${preferences.tileSymbols}');
    await _store.write(
      _howToSeen,
      (preferences.howToSeen.toList()..sort()).join(','),
    );
  }

  Future<String?> _text(String key) async =>
      await _store.contains(key) ? await _store.read(key) : null;

  Future<bool> _flag(String key, bool fallback) async {
    final text = await _text(key);
    return text == null ? fallback : text == 'true';
  }

  static Set<String> _gameIds(String? text) => {
    for (final id in (text ?? '').split(','))
      if (id.isNotEmpty) id,
  };

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return fallback;
  }
}
