import 'package:hexablock_application/hexablock_application.dart';

/// The audio output until the audio task plays the sounds of
/// `docs/ui/audio/`: it receives the switches and plays nothing.
class SilentAudioOutput implements IAudioOutput {
  /// Creates the output.
  const SilentAudioOutput();

  @override
  void applyPreferences(Preferences preferences) {}
}
