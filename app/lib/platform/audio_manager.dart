import 'package:hexablock_application/hexablock_application.dart';

import 'game_audio.dart';
import 'sound_player.dart';

/// Facade over the audio (FR-09; assignment §3.3): the use cases see only
/// [IAudioOutput] and the screens only [IGameAudio]. It respects the
/// switches of the last preferences it was given. One instance for the whole
/// app, created by the composition root (Singleton by injection).
class AudioManager implements IGameAudio {
  /// A manager over [effects] and [music], which plays [musicAsset]
  /// (relative to `assets/`; empty means no music).
  AudioManager(IEffectsPlayer effects, IMusicPlayer music, String musicAsset)
    : _effects = effects,
      _music = music,
      _musicAsset = musicAsset;

  final IEffectsPlayer _effects;
  final IMusicPlayer _music;
  final String _musicAsset;
  bool _effectsOn = false;
  bool _musicOn = false;
  bool _inForeground = true;

  bool get _musicPlaying => _musicOn && _inForeground;

  @override
  void applyPreferences(Preferences preferences) {
    _effectsOn = preferences.effectsOn;
    _switchMusic(
      () => _musicOn = preferences.musicOn && _musicAsset.isNotEmpty,
    );
  }

  /// Stops the music and the effects while the app is hidden, so nothing
  /// sounds from the background nor waits for the app to come back.
  void appHidden() {
    _switchMusic(() => _inForeground = false);
    _effects.silence();
  }

  /// Plays the music again when the app comes back, if it is on, and lets
  /// the effects sound.
  void appShown() => _switchMusic(() => _inForeground = true);

  void _switchMusic(void Function() change) {
    final wasPlaying = _musicPlaying;
    change();
    if (_musicPlaying && !wasPlaying) {
      _music.loop(_musicAsset);
    } else if (!_musicPlaying && wasPlaying) {
      _music.stop();
    }
  }

  @override
  void prepare(Set<String> assets) => _effects.prepare(assets);

  @override
  void play(String asset) {
    if (_effectsOn && _inForeground) {
      _effects.play(asset);
    }
  }
}
