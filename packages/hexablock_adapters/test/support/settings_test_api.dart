import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

/// Testing API of the settings view model (AGENTS.md §5).
///
/// The view model runs over the real use cases and the real preferences
/// repository, on an in-memory key-value store.
class SettingsTestApi {
  final InMemoryKeyValueStore _store = InMemoryKeyValueStore();
  late final KeyValuePreferencesRepository _repository =
      KeyValuePreferencesRepository(_store);
  late final SettingsViewModel _settings = SettingsViewModel(
    GetPreferencesUseCase(_repository, const _SilentAudio(), 'es'),
    ChangePreferencesUseCase(_repository, const _SilentAudio()),
  );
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

  /// The player picks the light theme and turns the symbols on.
  Future<void> whenThePlayerPicksTheLightThemeWithSymbols() async {
    await _settings.changeTheme(ThemeChoice.light);
    await _settings.changeTileSymbols(true);
  }

  /// How to play of [gameId] opened by itself the first time.
  Future<void> whenTheHowToPlayOfAGameIsShown(String gameId) =>
      _settings.markHowToSeen(gameId);

  /// How to play of [gameId] is remembered as seen, on screen and stored.
  Future<void> thenTheHowToPlayIsRememberedAsSeen(String gameId) async {
    expect(_settings.current.hasSeenHowTo(gameId), isTrue);
    expect((await _repository.load()).hasSeenHowTo(gameId), isTrue);
  }

  /// English is on screen and stored.
  Future<void> thenEnglishIsShownAndStored() async {
    expect(_settings.current.language, Language.en);
    expect((await _repository.load()).language, Language.en);
    expect(_redraws, greaterThan(0));
  }

  /// The light theme and the symbols are stored.
  Future<void> thenTheLightThemeWithSymbolsIsStored() async {
    final stored = await _repository.load();
    expect(stored.theme, ThemeChoice.light);
    expect(stored.tileSymbols, isTrue);
  }
}

/// A key-value store in memory.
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

class _SilentAudio implements IAudioOutput {
  const _SilentAudio();

  @override
  void applyPreferences(Preferences preferences) {}
}
