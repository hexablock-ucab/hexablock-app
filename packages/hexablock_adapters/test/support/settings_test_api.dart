import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

/// Testing API of [SettingsViewModel] and [HomeViewModel] (AGENTS.md §5):
/// the view models with stub use cases.
class SettingsTestApi {
  final _StubPreferences _preferences = _StubPreferences();
  late final SettingsViewModel _settings = SettingsViewModel(_preferences);
  int _redraws = 0;

  /// The settings screen is open.
  Future<SettingsTestApi> givenTheSettingsScreenIsOpen() async {
    _settings.addListener(() => _redraws++);
    await _settings.load();
    _redraws = 0;
    return this;
  }

  /// The player picks English.
  Future<void> whenThePlayerPicksEnglish() =>
      _settings.changeLanguage(Language.en);

  /// The player switches to the light theme and turns the symbols on.
  Future<void> whenThePlayerPicksTheLightThemeWithSymbols() async {
    await _settings.changeTheme(dark: false);
    await _settings.changeTileSymbols(on: true);
  }

  /// The screen shows and stores English, and redrew.
  void thenEnglishIsShownAndStored() {
    expect(_settings.current?.language, Language.en);
    expect(_preferences.stored.language, Language.en);
    expect(_redraws, greaterThan(0));
  }

  /// The light theme and the symbols are stored.
  void thenTheLightThemeWithSymbolsIsStored() {
    expect(_preferences.stored.darkTheme, isFalse);
    expect(_preferences.stored.tileSymbols, isTrue);
  }
}

class _StubPreferences implements ChangePreferencesUseCase {
  Preferences stored = const Preferences.firstLaunch(
    language: Language.es,
    darkTheme: true,
  );

  @override
  Future<Preferences> current() async => stored;

  @override
  Future<void> update(Preferences preferences) async {
    stored = preferences;
  }
}
