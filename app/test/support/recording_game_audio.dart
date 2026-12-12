import 'package:hexablock_app/platform/game_audio.dart';
import 'package:hexablock_application/hexablock_application.dart';

/// An audio that plays nothing and keeps what the player would hear.
class RecordingGameAudio implements IGameAudio {
  /// The names of the sounds played, in order, without folder or extension.
  final List<String> played = [];

  /// The files that are ready.
  Set<String> ready = {};

  bool _effectsOn = true;

  @override
  void applyPreferences(Preferences preferences) =>
      _effectsOn = preferences.effectsOn;

  @override
  void prepare(Set<String> assets) => ready = assets;

  @override
  void play(String asset) {
    if (_effectsOn) {
      played.add(asset.split('/').last.split('.').first);
    }
  }
}
