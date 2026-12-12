import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The effects that `AudioManager` plays. It hides the audio package, so the
/// manager is tested with a fake.
abstract interface class IEffectsPlayer {
  /// Keeps exactly [assets] (relative to `assets/`) loaded.
  void prepare(Set<String> assets);

  /// Plays [asset] once, over whatever is playing.
  void play(String asset);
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
void _quietly(Future<void> sound) =>
    unawaited(sound.catchError((Object error) => debugPrint('audio: $error')));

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
  static const int _mostVoices = 3;

  final Map<String, List<Future<AudioPlayer>>> _voices = {};
  final Map<String, int> _turns = {};
  Future<void> _loading = Future.value();

  @override
  void prepare(Set<String> assets) {
    for (final gone in _voices.keys.toSet().difference(assets)) {
      _turns.remove(gone);
      for (final voice in _voices.remove(gone)!) {
        _quietly(voice.then((player) => player.dispose()));
      }
    }
    // One after another, so opening a game does not stall on them.
    for (final asset in assets) {
      _loading = _loading.then((_) async {
        if (!_voices.containsKey(asset)) {
          await _addVoice(asset);
        }
      });
      _quietly(_loading);
    }
  }

  @override
  void play(String asset) {
    final voices = _voices[asset];
    if (voices == null) {
      _quietly(_addVoice(asset).then(_restart));
      return;
    }
    final turn = _turns.update(asset, (last) => last + 1, ifAbsent: () => 0);
    _quietly(voices[turn % voices.length].then(_restart));
    if (voices.length < _mostVoices) {
      _quietly(_addVoice(asset));
    }
  }

  Future<AudioPlayer> _addVoice(String asset) {
    final voice = _load(asset);
    _voices.putIfAbsent(asset, () => []).add(voice);
    return voice;
  }

  static Future<AudioPlayer> _load(String asset) async {
    final player = AudioPlayer();
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(asset));
    return player;
  }

  static Future<void> _restart(AudioPlayer player) async {
    await player.stop();
    await player.resume();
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
