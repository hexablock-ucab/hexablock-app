import 'package:hexablock_application/hexablock_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferences in `shared_preferences` (ADR-0007).
///
/// In `app/`, not in `hexablock_adapters`, because `shared_preferences` is a
/// Flutter plugin and the adapters stay pure Dart. Before the first change
/// it answers the preferences of a first launch: the device's language and
/// brightness (task 0008, S5 and S6).
class SharedPreferencesRepository implements IPreferencesRepository {
  /// Creates the repository; [deviceLanguage] and [deviceDark] are the
  /// defaults of a first launch.
  SharedPreferencesRepository({
    required this.deviceLanguage,
    required this.deviceDark,
  });

  /// The language of a first launch.
  final Language deviceLanguage;

  /// The theme of a first launch.
  final bool deviceDark;

  static const String _music = 'preferences.music';
  static const String _effects = 'preferences.effects';
  static const String _language = 'preferences.language';
  static const String _dark = 'preferences.dark';
  static const String _symbols = 'preferences.symbols';

  @override
  Future<Preferences> load() async {
    final store = await SharedPreferences.getInstance();
    final first = Preferences.firstLaunch(
      language: deviceLanguage,
      darkTheme: deviceDark,
    );
    final languageName = store.getString(_language);
    return Preferences(
      musicOn: store.getBool(_music) ?? first.musicOn,
      effectsOn: store.getBool(_effects) ?? first.effectsOn,
      language:
          Language.values.where((l) => l.name == languageName).firstOrNull ??
          first.language,
      darkTheme: store.getBool(_dark) ?? first.darkTheme,
      tileSymbols: store.getBool(_symbols) ?? first.tileSymbols,
    );
  }

  @override
  Future<void> save(Preferences preferences) async {
    final store = await SharedPreferences.getInstance();
    await store.setBool(_music, preferences.musicOn);
    await store.setBool(_effects, preferences.effectsOn);
    await store.setString(_language, preferences.language.name);
    await store.setBool(_dark, preferences.darkTheme);
    await store.setBool(_symbols, preferences.tileSymbols);
  }
}
