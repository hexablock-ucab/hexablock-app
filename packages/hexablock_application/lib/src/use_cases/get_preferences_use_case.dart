import '../ports/input/get_preferences_use_case.dart';
import '../ports/output/audio_output.dart';
import '../ports/output/preferences_repository.dart';
import '../session/preferences.dart';

/// Reads the preferences and applies the sound ones (FR-09, FR-10, FR-18).
///
/// On the first launch nothing is stored: the preferences are
/// [Preferences.firstLaunch] of the phone's language, and they are stored at
/// once. Either way the audio output gets them, so a muted app stays muted
/// after a restart (FR-09).
class GetPreferencesUseCase implements IGetPreferencesUseCase {
  /// A use case over [repository] and [audio]; [deviceLanguage] is the
  /// phone's language code.
  GetPreferencesUseCase(
    IPreferencesRepository repository,
    IAudioOutput audio,
    String deviceLanguage,
  ) : _repository = repository,
      _audio = audio,
      _deviceLanguage = deviceLanguage;

  final IPreferencesRepository _repository;
  final IAudioOutput _audio;
  final String _deviceLanguage;

  @override
  Future<Preferences> execute() async {
    final Preferences preferences;
    if (await _repository.hasStored()) {
      preferences = await _repository.load();
    } else {
      preferences = Preferences.firstLaunch(_deviceLanguage);
      await _repository.save(preferences);
    }
    _audio.applyPreferences(preferences);
    return preferences;
  }
}
