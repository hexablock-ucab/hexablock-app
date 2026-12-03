import '../../session/preferences.dart';

/// The audio device (output port, FR-09).
abstract interface class IAudioOutput {
  /// Applies the music and effects switches of [preferences] at once.
  void applyPreferences(Preferences preferences);
}
