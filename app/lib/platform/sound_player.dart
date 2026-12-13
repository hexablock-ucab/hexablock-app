import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../theme/onix_motion.dart';

/// The effects that `AudioManager` plays. It hides the audio package, so the
/// manager is tested with a fake.
abstract interface class IEffectsPlayer {
  /// Keeps exactly [assets] (relative to `assets/`) loaded.
  void prepare(Set<String> assets);

  /// Plays [asset] once, over whatever is playing.
  void play(String asset);

  /// Stops what plays and forgets what has not sounded yet.
  void silence();
}

/// The music that `AudioManager` plays.
abstract interface class IMusicPlayer {
  /// Plays [asset] (relative to `assets/`) again and again.
  void loop(String asset);

  /// Stops it.
  void stop();
}

/// Plays [sound] without waiting for it: a sound that fails is reported in
/// the debug log and never stops the game.
void _quietly(Future<void> sound) => unawaited(_reported(sound));

/// [sound], which no longer fails: the debug log has its error. Not
/// `catchError`, which needs the value of a future that has one.
Future<void> _reported(Future<void> sound) => sound.then<void>(
  (_) {},
  onError: (Object error) => debugPrint('audio: $error'),
);

/// The music over one player of the `audioplayers` package.
class AudioplayersMusicPlayer implements IMusicPlayer {
  /// The music on [player].
  AudioplayersMusicPlayer(AudioPlayer player) : _player = player;

  final AudioPlayer _player;

  @override
  void loop(String asset) => _quietly(
    _player
        .setReleaseMode(ReleaseMode.loop)
        .then((_) => _player.play(AssetSource(asset))),
  );

  @override
  void stop() => _quietly(_player.stop());
}

/// The effects over the `audioplayers` package in its low latency mode: one
/// loaded player per sound. A sound that comes back gets up to
/// [_mostVoices] players that take turns, so two equal merges or two equal
/// steps of a wave do not cut each other.
class AudioplayersEffectsPlayer implements IEffectsPlayer {
  /// The effects on the players that [newPlayer] creates.
  AudioplayersEffectsPlayer({this._newPlayer = AudioPlayer.new});

  static const int _mostVoices = 3;

  final AudioPlayer Function() _newPlayer;

  final Map<String, List<Future<AudioPlayer>>> _voices = {};
  final Map<String, int> _turns = {};
  int _silences = 0;

  /// The players asked to play that have not started, and the ones that
  /// started too late to be heard.
  final Set<AudioPlayer> _starting = {};
  final Set<AudioPlayer> _muted = {};
  Future<void> _loading = Future.value();

  /// The sounds of the last [prepare]: a load that waits its turn for a game
  /// before is skipped.
  Set<String> _wanted = const {};

  @override
  void prepare(Set<String> assets) {
    _wanted = assets;
    for (final gone in _voices.keys.toSet().difference(assets)) {
      _turns.remove(gone);
      for (final voice in _voices.remove(gone)!) {
        _quietly(
          voice.then((player) {
            _muted.remove(player);
            return player.dispose();
          }),
        );
      }
    }
    // One after another, so opening a game does not stall on them; one that
    // fails does not stop the next.
    for (final asset in assets) {
      _loading = _loading.then((_) async {
        if (_wanted.contains(asset) && !_voices.containsKey(asset)) {
          await _reported(_addVoice(asset));
        }
      });
    }
  }

  @override
  void play(String asset) {
    final voices = _voices[asset];
    if (voices == null) {
      _quietly(_sound(_addVoice(asset)));
      return;
    }
    final turn = _turns.update(asset, (last) => last + 1, ifAbsent: () => 0);
    _quietly(_sound(voices[turn % voices.length]));
    if (voices.length < _mostVoices) {
      _quietly(_addVoice(asset));
    }
  }

  @override
  void silence() {
    _silences++;
    for (final player in {..._starting}) {
      _quietly(_mute(player));
    }
    for (final voice in _voices.values.expand((voices) => voices)) {
      _quietly(voice.then((player) => player.stop()));
    }
  }

  /// Plays [voice], unless it is not ready in time or the sounds were
  /// silenced meanwhile. One that does not start in time is muted: a browser
  /// keeps it waiting until it lets the page sound, and then every sound
  /// that waits would play at once.
  Future<void> _sound(Future<AudioPlayer> voice) async {
    final silences = _silences;
    final waited = Stopwatch()..start();
    final player = await voice;
    if (silences != _silences || waited.elapsed > OnixMotion.soundDelay) {
      return;
    }
    if (_muted.remove(player)) {
      await player.setVolume(1);
    }
    await player.stop();
    _starting.add(player);
    await player
        .resume()
        .timeout(OnixMotion.soundDelay, onTimeout: () => _mute(player))
        .whenComplete(() => _starting.remove(player));
  }

  Future<void> _mute(AudioPlayer player) {
    _muted.add(player);
    return player.setVolume(0);
  }

  Future<AudioPlayer> _addVoice(String asset) {
    final voice = _load(asset);
    final voices = _voices.putIfAbsent(asset, () => [])..add(voice);
    // Without a voice that failed, the next play of the sound tries again.
    _quietly(
      voice.then<void>(
        (_) {},
        onError: (_) {
          voices.remove(voice);
          if (voices.isEmpty && identical(_voices[asset], voices)) {
            _voices.remove(asset);
          }
        },
      ),
    );
    return voice;
  }

  Future<AudioPlayer> _load(String asset) async {
    // Nobody reads where an effect is. Followed, a sound of the low latency
    // mode is asked for its position at every frame for ever, as it never says
    // it ended, and the calls pile up until new sounds start late.
    final player = _newPlayer()..positionUpdater = null;
    try {
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(asset));
    } on Object {
      _quietly(player.dispose());
      rethrow;
    }
    return player;
  }
}

/// How the sounds of the app live with the rest of the phone (spec §10.2):
/// they respect the silent switch of the iPhone and play along with the
/// music of another app.
AudioContext onixAudioContext() => AudioContext(
  android: const AudioContextAndroid(
    contentType: AndroidContentType.sonification,
    usageType: AndroidUsageType.game,
    audioFocus: AndroidAudioFocus.none,
  ),
  iOS: AudioContextConfig(respectSilence: true).buildIOS(),
);
