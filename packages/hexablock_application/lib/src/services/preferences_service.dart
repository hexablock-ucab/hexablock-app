import '../ports/input/change_preferences_use_case.dart';
import '../ports/output/audio_output.dart';
import '../ports/output/preferences_repository.dart';
import '../session/preferences.dart';

/// Reads and stores the preferences, and applies the sound ones to the audio
/// output at once, so muting needs no restart (FR-09).
class PreferencesService implements ChangePreferencesUseCase {
  /// Creates the service.
  PreferencesService(this._repository, this._audio);

  final IPreferencesRepository _repository;
  final IAudioOutput _audio;

  @override
  Future<Preferences> current() async {
    final preferences = await _repository.load();
    _audio.applyPreferences(preferences);
    return preferences;
  }

  @override
  Future<void> update(Preferences preferences) async {
    _audio.applyPreferences(preferences);
    await _repository.save(preferences);
  }
}
