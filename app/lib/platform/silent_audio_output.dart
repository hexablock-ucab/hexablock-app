import 'package:hexablock_application/hexablock_application.dart';

/// The audio output of the tests and of a device without sound: it
/// receives the switches and plays nothing (the app uses `AudioManager`).
class SilentAudioOutput implements IAudioOutput {
  /// Creates the output.
  const SilentAudioOutput();

  @override
  void applyPreferences(Preferences preferences) {}
}
