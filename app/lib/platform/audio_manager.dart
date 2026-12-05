import 'package:hexablock_application/hexablock_application.dart';

import 'sound_player.dart';

/// Facade over the audio (FR-09; assignment §3.3): the use cases see only
/// [IAudioOutput]. As an [ISessionListener] it plays the cue of each session
/// update, respecting the switches of the last preferences it was given.
///
/// [cues] maps an effect kind to its asset, strongest first: when one update
/// carries several effects (a placement that clears lines), only the first
/// kind of [cues] that the update has is played. Kinds without a cue play
/// nothing, so a new variant's events need no code here. One instance for
/// the whole app, created by the composition root (Singleton by injection).
class AudioManager implements IAudioOutput, ISessionListener {
  /// A manager playing [cues] on [effects] and [musicAsset] (relative to
  /// `assets/`; empty means no music yet) on [music].
  AudioManager(
    Map<String, String> cues,
    ISoundPlayer effects,
    ISoundPlayer music,
    String musicAsset,
  ) : _cues = Map.unmodifiable(cues),
      _effects = effects,
      _music = music,
      _musicAsset = musicAsset;

  final Map<String, String> _cues;
  final ISoundPlayer _effects;
  final ISoundPlayer _music;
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

  /// Stops the music while the app is hidden, so it never sounds from the
  /// background.
  void appHidden() => _switchMusic(() => _inForeground = false);

  /// Plays the music again when the app comes back, if it is on.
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
  void onSessionUpdated(SessionUpdate update) {
    if (!_effectsOn) {
      return;
    }
    final kinds = {for (final effect in update.effects) effect.kind};
    for (final cue in _cues.entries) {
      if (kinds.contains(cue.key)) {
        _effects.play(cue.value);
        return;
      }
    }
  }
}
