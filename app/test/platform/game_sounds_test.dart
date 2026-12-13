import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/platform/game_feedback.dart';
import 'package:hexablock_app/platform/game_sounds.dart';

import '../support/recording_game_audio.dart';

void main() {
  test('should_have_a_file_for_every_sound_when_the_app_ships', () {
    final files = {
      for (final file in Directory('assets/audio').listSync())
        'audio/${file.uri.pathSegments.last}',
    };

    final missing = GameSounds.everyAsset.difference(files);
    final unused = files.difference(GameSounds.everyAsset);

    expect(missing, isEmpty);
    expect(unused, {'audio/music_loop.wav'});
  });

  test('should_rise_two_semitones_up_to_six_when_the_streak_grows', () {
    final audio = RecordingGameAudio();
    final feedback = GameFeedback([GameSounds(audio)]);

    for (var streak = 1; streak <= 5; streak++) {
      feedback.give(GameMoment.ringLeaves, note: 2, streak: streak);
    }

    expect(audio.played, [
      'pop_s0_02',
      'pop_s2_02',
      'pop_s4_02',
      'pop_s6_02',
      'pop_s6_02',
    ]);
  });

  test('should_stay_on_the_last_note_when_a_run_is_longer_than_the_scale', () {
    final audio = RecordingGameAudio();
    final feedback = GameFeedback([GameSounds(audio)]);

    feedback
      ..give(GameMoment.tileLands, note: -3)
      ..give(GameMoment.tileLands, note: 40)
      ..give(GameMoment.greatMerge, note: 65536);

    expect(audio.played, ['land_00', 'land_13', 'merge_16384']);
  });

  test('should_have_its_runs_ready_when_a_game_opens', () {
    final audio = RecordingGameAudio();
    final sounds = GameSounds(audio, runs: CompositionRoot.soundRuns);

    sounds.prepareFor('hexa-merge');

    expect(
      audio.ready,
      containsAll(['audio/merge_0002.wav', 'audio/drop.wav']),
    );
    expect(audio.ready, isNot(contains('audio/land_00.wav')));
  });
}
