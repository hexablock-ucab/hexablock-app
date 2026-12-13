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

  // The package asks a playing player for its position at every frame, and in
  // low latency mode a sound never says it ended: every one played would be
  // asked for ever.
  test('should_not_follow_the_position_of_an_effect_when_it_loads', () async {
    final phone = _Phone();

    AudioplayersEffectsPlayer(newPlayer: phone.newPlayer)
        .prepare({'lift.wav', 'drop.wav'});
    await pumpEventQueue();

    expect(phone.followed, 0);
  });

  test('should_forget_the_sounds_that_wait_when_it_is_silenced', () async {
    final phone = _Phone()..busy = Completer();
    final effects = AudioplayersEffectsPlayer(newPlayer: phone.newPlayer)
      ..prepare({'land.wav', 'drop.wav'})
      ..play('land.wav')
      ..play('drop.wav');

    effects.silence();
    phone.busy.complete();
    await pumpEventQueue();

    expect(phone.played, isEmpty);
  });

  testWidgets('should_drop_a_sound_when_it_cannot_start_in_time', (
    tester,
  ) async {
    final browser = _Phone()..asleep = Completer();
    final effects = AudioplayersEffectsPlayer(newPlayer: browser.newPlayer)
      ..prepare({'orb.wav'});
    await tester.pump();

    effects.play('orb.wav');
    await tester.pump(const Duration(seconds: 1));
    browser.asleep!.complete();
    browser.asleep = null;
    effects.play('orb.wav');
    await tester.pump();

    expect(browser.played, ['orb.wav']);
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

  /// Until it completes, what plays waits, as in a browser that has not let
  /// the page sound yet; null when it sounds at once.
  Completer<void>? asleep;
  final List<String> loaded = [];
  final List<String> played = [];
  int disposed = 0;

  /// The players whose position is asked at every frame, as a new one is.
  int followed = 0;

  AudioPlayer newPlayer() {
    followed++;
    return _PhonePlayer(this);
  }
}

class _PhonePlayer extends Fake implements AudioPlayer {
  _PhonePlayer(this._phone);

  final _Phone _phone;
  String _asset = '';

  @override
  set positionUpdater(PositionUpdater? updater) {
    if (updater == null) {
      _phone.followed--;
    }
  }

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

  double _volume = 1;

  @override
  Future<void> setVolume(double volume) async => _volume = volume;

  @override
  Future<void> resume() async {
    await _phone.asleep?.future;
    if (_volume > 0) {
      _phone.played.add(_asset);
    }
  }

  @override
  Future<void> dispose() async => _phone.disposed++;
}
