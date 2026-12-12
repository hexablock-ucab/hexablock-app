import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/audio_manager.dart';
import 'package:hexablock_app/platform/sound_player.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

void main() {
  const cues = {
    'lines-cleared': 'audio/confirmation_002.wav',
    'move-applied': 'audio/drop_002.wav',
  };

  test('should_play_only_the_strongest_cue_when_a_placement_clears_lines', () {
    final effects = _RecordingSoundPlayer();
    final audio = AudioManager(cues, effects, _RecordingSoundPlayer(), '')
      ..applyPreferences(Preferences.firstLaunch('es'));

    audio.onSessionUpdated(_update(['move-applied', 'lines-cleared']));

    expect(effects.played, ['audio/confirmation_002.wav']);
  });

  test('should_play_nothing_when_no_effect_of_the_update_has_a_cue', () {
    final effects = _RecordingSoundPlayer();
    final audio = AudioManager(cues, effects, _RecordingSoundPlayer(), '')
      ..applyPreferences(Preferences.firstLaunch('es'));

    audio.onSessionUpdated(_update(['tile-spawned']));

    expect(effects.played, isEmpty);
  });

  test('should_play_nothing_when_the_player_muted_the_effects', () {
    final effects = _RecordingSoundPlayer();
    final audio = AudioManager(cues, effects, _RecordingSoundPlayer(), '')
      ..applyPreferences(Preferences.firstLaunch('es').withEffects(false));

    audio.onSessionUpdated(_update(['move-applied']));

    expect(effects.played, isEmpty);
  });

  test(
    'should_loop_the_music_once_and_stop_it_when_the_player_switches_it',
    () {
      final music = _RecordingSoundPlayer();
      final audio = AudioManager(
        cues,
        _RecordingSoundPlayer(),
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
      final music = _RecordingSoundPlayer();
      final audio = AudioManager(
        cues,
        _RecordingSoundPlayer(),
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

  test('should_play_no_music_when_the_app_has_no_music_asset', () {
    final music = _RecordingSoundPlayer();
    final audio = AudioManager(cues, _RecordingSoundPlayer(), music, '');

    audio.applyPreferences(Preferences.firstLaunch('es'));

    expect(music.looped, isEmpty);
  });
}

SessionUpdate _update(List<String> kinds) => SessionUpdate(
  SessionView(
    BoardView(const []),
    const [],
    const [],
    PhaseKind.playing,
    false,
    false,
    false,
    0,
    TrayUse.none,
    const [],
  ),
  [
    for (final kind in kinds)
      (kind: kind, cells: const <List<int>>[], amount: 0),
  ],
  '',
  (key: '', args: const {}),
);

class _RecordingSoundPlayer implements ISoundPlayer {
  final List<String> played = [];
  final List<String> looped = [];
  int stops = 0;

  @override
  void play(String asset) => played.add(asset);

  @override
  void loop(String asset) => looped.add(asset);

  @override
  void stop() => stops++;
}
