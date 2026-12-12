import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/sound_player.dart';

void main() {
  test('should_load_the_other_sounds_when_one_fails_to_load', () async {
    final phone = _Phone()..broken.add('lift.wav');
    final effects = AudioplayersEffectsPlayer(newPlayer: phone.newPlayer);

    effects.prepare({'lift.wav', 'drop.wav'});
    await pumpEventQueue();

    expect(phone.loaded, ['drop.wav']);
    expect(phone.disposed, 1);
  });

  test('should_load_the_sounds_of_the_next_game_when_one_failed', () async {
    final phone = _Phone()..broken.add('lift.wav');
    final effects = AudioplayersEffectsPlayer(newPlayer: phone.newPlayer)
      ..prepare({'lift.wav'});
    await pumpEventQueue();

    effects.prepare({'merge.wav'});
    await pumpEventQueue();

    expect(phone.loaded, ['merge.wav']);
  });

  test('should_play_the_sound_when_it_failed_to_load_before', () async {
    final phone = _Phone()..broken.add('lift.wav');
    final effects = AudioplayersEffectsPlayer(newPlayer: phone.newPlayer)
      ..prepare({'lift.wav'});
    await pumpEventQueue();
    phone.broken.clear();

    effects.play('lift.wav');
    await pumpEventQueue();

    expect(phone.played, ['lift.wav']);
  });

  test('should_skip_the_sounds_of_the_last_game_when_another_opens', () async {
    final phone = _Phone()..busy = Completer();
    final effects = AudioplayersEffectsPlayer(newPlayer: phone.newPlayer)
      ..prepare({'land.wav', 'pop.wav', 'drop.wav'});
    await pumpEventQueue();

    effects.prepare({'merge.wav', 'drop.wav'});
    phone.busy.complete();
    await pumpEventQueue();

    expect(phone.loaded, ['land.wav', 'drop.wav', 'merge.wav']);
    expect(phone.disposed, 1);
  });
}

/// The audio of a phone, which loads nothing until [busy] completes and
/// cannot load what is [broken].
class _Phone {
  final Set<String> broken = {};
  Completer<void> busy = Completer()..complete();
  final List<String> loaded = [];
  final List<String> played = [];
  int disposed = 0;

  AudioPlayer newPlayer() => _PhonePlayer(this);
}

class _PhonePlayer extends Fake implements AudioPlayer {
  _PhonePlayer(this._phone);

  final _Phone _phone;
  String _asset = '';

  @override
  Future<void> setPlayerMode(PlayerMode mode) async {}

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> setSource(Source source) async {
    _asset = (source as AssetSource).path;
    await _phone.busy.future;
    if (_phone.broken.contains(_asset)) {
      throw StateError('cannot load $_asset');
    }
    _phone.loaded.add(_asset);
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> resume() async => _phone.played.add(_asset);

  @override
  Future<void> dispose() async => _phone.disposed++;
}
