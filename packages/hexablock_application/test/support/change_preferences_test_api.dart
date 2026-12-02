import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

/// Testing API of [ChangePreferencesUseCase] (AGENTS.md §5): it holds the
/// service under test with an in-memory repository and a recording audio
/// output.
class ChangePreferencesTestApi {
  final _InMemoryPreferences _repository = _InMemoryPreferences();
  final _RecordingAudio _audio = _RecordingAudio();
  late final PreferencesService _service = PreferencesService(
    _repository,
    _audio,
  );

  /// Stored preferences with the given values; the rest as a first launch.
  ChangePreferencesTestApi givenStoredPreferences({
    bool musicOn = true,
    Language language = Language.es,
  }) {
    _repository.stored = const Preferences.firstLaunch(
      language: Language.es,
      darkTheme: true,
    ).copyWith(musicOn: musicOn, language: language);
    return this;
  }

  /// The player opens the app and the preferences are read.
  Future<Preferences> whenTheAppReadsThePreferences() => _service.current();

  /// The player switches the music on or off.
  Future<void> whenThePlayerSwitchesTheMusic({required bool on}) async {
    final current = await _service.current();
    await _service.update(current.copyWith(musicOn: on));
  }

  /// The player picks [language].
  Future<void> whenThePlayerPicksTheLanguage(Language language) async {
    final current = await _service.current();
    await _service.update(current.copyWith(language: language));
  }

  /// The audio output received the music switch [on] last.
  void thenTheMusicIs({required bool on}) => expect(_audio.last?.musicOn, on);

  /// The stored language is [language].
  void thenTheStoredLanguageIs(Language language) =>
      expect(_repository.stored.language, language);
}

class _InMemoryPreferences implements IPreferencesRepository {
  Preferences stored = const Preferences.firstLaunch(
    language: Language.es,
    darkTheme: true,
  );

  @override
  Future<Preferences> load() async => stored;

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
