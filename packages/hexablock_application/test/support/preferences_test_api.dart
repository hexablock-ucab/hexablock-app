import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

/// Testing API of the preferences use cases (AGENTS.md §5).
///
/// The tests say what happens in the words of the player; this class builds
/// the use cases over an in-memory repository and a recording audio output.
class PreferencesTestApi {
  final _InMemoryPreferences _repository = _InMemoryPreferences();
  final _RecordingAudio _audio = _RecordingAudio();
  String _deviceLanguage = 'es';
  Preferences? _read;

  /// The phone is set to [language] (a language code).
  PreferencesTestApi givenThePhoneLanguage(String language) {
    _deviceLanguage = language;
    return this;
  }

  /// Preferences were stored by an earlier launch.
  PreferencesTestApi givenStoredPreferences({
    bool musicOn = true,
    Language language = Language.es,
    ThemeChoice theme = ThemeChoice.dark,
  }) {
    _repository.stored = Preferences(musicOn, true, language, theme, false);
    return this;
  }

  /// The app opens and reads the preferences.
  Future<void> whenTheAppReadsThePreferences() async {
    _read = await GetPreferencesUseCase(
      _repository,
      _audio,
      _deviceLanguage,
    ).execute();
  }

  /// The player switches the music.
  Future<void> whenThePlayerSwitchesTheMusic({required bool on}) =>
      _change((p) => p.withMusic(on));

  /// The player picks a language.
  Future<void> whenThePlayerPicksTheLanguage(Language language) =>
      _change((p) => p.withLanguage(language));

  /// The player picks a theme.
  Future<void> whenThePlayerPicksTheTheme(ThemeChoice theme) =>
      _change((p) => p.withTheme(theme));

  Future<void> _change(Preferences Function(Preferences) edit) async {
    await whenTheAppReadsThePreferences();
    await ChangePreferencesUseCase(_repository, _audio).execute(edit(_read!));
  }

  /// The preferences the app read.
  void thenTheAppReads({
    required Language language,
    required ThemeChoice theme,
    required bool musicOn,
  }) {
    expect(_read!.language, language);
    expect(_read!.theme, theme);
    expect(_read!.musicOn, musicOn);
  }

  /// What the audio output was last told about the music.
  void thenTheMusicIs({required bool on}) => expect(_audio.last?.musicOn, on);

  /// What is stored.
  void thenTheStoredLanguageIs(Language language) =>
      expect(_repository.stored?.language, language);

  /// The stored theme.
  void thenTheStoredThemeIs(ThemeChoice theme) =>
      expect(_repository.stored?.theme, theme);
}

class _InMemoryPreferences implements IPreferencesRepository {
  Preferences? stored;

  @override
  Future<bool> hasStored() async => stored != null;

  @override
  Future<Preferences> load() async => stored!;

  @override
  Future<void> save(Preferences preferences) async {
    stored = preferences;
  }
}

class _RecordingAudio implements IAudioOutput {
  Preferences? last;

  @override
  void applyPreferences(Preferences preferences) => last = preferences;
}
