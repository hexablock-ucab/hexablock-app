import 'package:hexablock_application/hexablock_application.dart';

/// The audio of the app as its screens see it: besides the switches of the
/// preferences (FR-09), it plays the sound of each moment.
abstract interface class IGameAudio implements IAudioOutput {
  /// Keeps exactly [assets] (relative to `assets/`) ready, so each one
  /// sounds the instant it is asked for.
  void prepare(Set<String> assets);

  /// Plays [asset] once, if the effects are on.
  void play(String asset);
}
