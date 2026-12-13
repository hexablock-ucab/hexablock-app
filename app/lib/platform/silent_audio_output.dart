import 'package:hexablock_application/hexablock_application.dart';

import 'game_audio.dart';

/// The audio of the tests and of a device without sound: it receives the
/// switches and plays nothing (the app uses `AudioManager`).
class SilentAudioOutput implements IGameAudio {
  /// Creates the output.
  const SilentAudioOutput();

  @override
  void applyPreferences(Preferences preferences) {}

  @override
  void prepare(Set<String> assets) {}

  @override
  void play(String asset) {}
}
