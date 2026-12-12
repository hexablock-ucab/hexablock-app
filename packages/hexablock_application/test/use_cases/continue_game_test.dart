import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/apply_move_test_api.dart';

void main() {
  test(
    'should_resume_the_saved_lines_game_when_merge_was_played_after_it',
    () async {
      final api = ApplyMoveTestApi();
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenPlayedAndLeft('hexa-merge');

      final result = await api.whenPlayerContinues('hexa-lines');

      api.thenPlaying(result, 'hexa-lines');
    },
  );

  test(
    'should_restart_the_last_level_played_when_a_level_game_is_continued',
    () async {
      final api = ApplyMoveTestApi();
      await api.givenPlayedAndLeft('hexa-fit', levelId: 'hexa-fit-001');

      final result = await api.whenPlayerContinues('hexa-fit');

      api.thenPlaying(result, 'hexa-fit', levelId: 'hexa-fit-001');
    },
  );

  test(
    'should_start_a_new_endless_game_when_nothing_of_that_game_is_saved',
    () async {
      final api = ApplyMoveTestApi();
      await api.givenPlayedAndLeft('hexa-fit', levelId: 'hexa-fit-001');

      final result = await api.whenPlayerContinues('hexa-merge');

      api.thenPlaying(result, 'hexa-merge');
    },
  );

  test(
    'should_start_the_first_level_when_another_game_was_played_last',
    () async {
      final api = ApplyMoveTestApi();
      await api.givenPlayedAndLeft('hexa-lines');

      final result = await api.whenPlayerContinues('hexa-fit');

      api.thenPlaying(result, 'hexa-fit', levelId: 'hexa-fit-001');
    },
  );

  test(
    'should_remember_the_resumed_game_as_last_played_when_it_is_continued',
    () async {
      final api = ApplyMoveTestApi();
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenPlayedAndLeft('hexa-merge');

      await api.whenPlayerContinues('hexa-lines');

      expect(
        (await api.savedGames.lastPlayed(ProgressOwner.guest())).gameId,
        'hexa-lines',
      );
    },
  );
}
