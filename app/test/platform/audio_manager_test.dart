import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/audio_manager.dart';
import 'package:hexablock_app/platform/sound_player.dart';
import 'package:hexablock_application/hexablock_application.dart';

void main() {
  test('should_play_the_sound_when_the_effects_are_on', () {
    final effects = _RecordingEffectsPlayer();
    final audio = AudioManager(effects, _RecordingMusicPlayer(), '')
      ..applyPreferences(Preferences.firstLaunch('es'));

    audio.play('audio/drop.wav');

    expect(effects.played, ['audio/drop.wav']);
  });

  test('should_play_nothing_when_the_player_muted_the_effects', () {
    final effects = _RecordingEffectsPlayer();
    final audio = AudioManager(effects, _RecordingMusicPlayer(), '')
      ..applyPreferences(Preferences.firstLaunch('es').withEffects(false));

    audio.play('audio/drop.wav');

    expect(effects.played, isEmpty);
  });

  test(
    'should_loop_the_music_once_and_stop_it_when_the_player_switches_it',
    () {
      final music = _RecordingMusicPlayer();
      final audio = AudioManager(
        _RecordingEffectsPlayer(),
        music,
        'audio/music.ogg',
      );
      final on = Preferences.firstLaunch('es');

      audio
        ..applyPreferences(on)
        ..applyPreferences(on.withEffects(false))
        ..applyPreferences(on.withMusic(false));

      expect(music.looped, ['audio/music.ogg']);
      expect(music.stops, 1);
    },
  );

  test(
    'should_stop_the_music_and_play_it_again_when_the_app_is_hidden_and_shown',
    () {
      final music = _RecordingMusicPlayer();
      final audio = AudioManager(
        _RecordingEffectsPlayer(),
        music,
        'audio/music.wav',
      )..applyPreferences(Preferences.firstLaunch('es'));

      audio
        ..appHidden()
        ..appHidden()
        ..appShown();

      expect(music.stops, 1);
      expect(music.looped, ['audio/music.wav', 'audio/music.wav']);
    },
  );

  test('should_silence_the_effects_when_the_app_hides', () {
    final effects = _RecordingEffectsPlayer();
    final audio = AudioManager(effects, _RecordingMusicPlayer(), '')
      ..applyPreferences(Preferences.firstLaunch('es'))
      ..play('audio/drop.wav');

    audio
      ..appHidden()
      ..play('audio/orb.wav')
      ..appShown()
      ..play('audio/lift.wav');

    expect(effects.played, ['audio/drop.wav', 'audio/lift.wav']);
    expect(effects.silences, 1);
  });

  test('should_play_no_music_when_the_app_has_no_music_asset', () {
    final music = _RecordingMusicPlayer();
    final audio = AudioManager(_RecordingEffectsPlayer(), music, '');

    audio.applyPreferences(Preferences.firstLaunch('es'));

    expect(music.looped, isEmpty);
  });
}

class _RecordingEffectsPlayer implements IEffectsPlayer {
  final List<String> played = [];

  @override
  void prepare(Set<String> assets) {}

  @override
  void play(String asset) => played.add(asset);

  int silences = 0;

  @override
  void silence() => silences++;
}

class _RecordingMusicPlayer implements IMusicPlayer {
  final List<String> looped = [];
  int stops = 0;

  @override
  void loop(String asset) => looped.add(asset);

  @override
  void stop() => stops++;
}
