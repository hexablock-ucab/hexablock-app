import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// One channel of sound that `AudioManager` drives: the effects or the
/// music. It hides the audio package, so the manager is tested with a fake.
abstract interface class ISoundPlayer {
  /// Plays the asset at [asset] (relative to `assets/`) once.
  void play(String asset);

  /// Plays the asset at [asset] (relative to `assets/`) again and again.
  void loop(String asset);

  /// Stops whatever is playing.
  void stop();
}

/// An [ISoundPlayer] over one player of the `audioplayers` package. A sound
/// that fails to play is reported in the debug log and never stops the game.
class AudioplayersSoundPlayer implements ISoundPlayer {
  /// A channel over [player].
  AudioplayersSoundPlayer(AudioPlayer player) : _player = player;

  final AudioPlayer _player;

  @override
  void play(String asset) => _quietly(_player.play(AssetSource(asset)));

  @override
  void loop(String asset) => _quietly(
    _player
        .setReleaseMode(ReleaseMode.loop)
        .then((_) => _player.play(AssetSource(asset))),
  );

  @override
  void stop() => _quietly(_player.stop());

  static void _quietly(Future<void> sound) => unawaited(
    sound.catchError((Object error) => debugPrint('audio: $error')),
  );
}
