import '../ports/input/change_preferences_use_case.dart';
import '../ports/output/audio_output.dart';
import '../ports/output/preferences_repository.dart';
import '../session/preferences.dart';

/// Stores the preferences and applies the sound ones at once, so mute takes
/// effect without a restart (FR-09, FR-10, FR-18).
class ChangePreferencesUseCase implements IChangePreferencesUseCase {
  /// A use case over [repository] and [audio].
  ChangePreferencesUseCase(
    IPreferencesRepository repository,
    IAudioOutput audio,
  ) : _repository = repository,
      _audio = audio;

  final IPreferencesRepository _repository;
  final IAudioOutput _audio;

  @override
  Future<void> execute(Preferences preferences) async {
    _audio.applyPreferences(preferences);
    await _repository.save(preferences);
  }
}
