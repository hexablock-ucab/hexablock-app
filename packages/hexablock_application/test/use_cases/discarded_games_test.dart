import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/apply_move_test_api.dart';

/// A saved game that a new one replaces is over: its score counts as if the
/// player had lost it (RANK-4; FR-36, FR-67).
void main() {
  late ApplyMoveTestApi api;

  setUp(() => api = ApplyMoveTestApi());

  test(
    'should_record_the_score_when_a_new_game_discards_the_saved_one',
    () async {
      final score = await api.givenALinesGameLeftWithItsScore();

      await api.whenPlayerStarts('hexa-lines');

      expect(await api.bestScoreOf('hexa-lines'), score);
    },
  );

  test(
    'should_record_the_score_when_the_player_restarts_from_the_pause',
    () async {
      await api.givenALinesLineCleared();
      final score = api.scoreShown;
      await api.pauseGame.execute();

      await api.retryGame.execute(api.screenListener);

      expect(await api.bestScoreOf('hexa-lines'), score);
    },
  );

  test('should_wait_to_be_sent_when_a_discarded_score_is_a_new_best', () async {
    await api.givenALinesGameLeftWithItsScore();

    await api.whenPlayerStarts('hexa-lines');

    expect(await api.progress.pendingGames(ProgressOwner.guest()), [
      'hexa-lines',
    ]);
  });

  test('should_keep_the_best_when_the_discarded_score_is_lower', () async {
    await api.givenABestScoreOf('hexa-lines', 9000);
    await api.givenALinesGameLeftWithItsScore();

    await api.whenPlayerStarts('hexa-lines');

    expect(await api.bestScoreOf('hexa-lines'), 9000);
    expect(await api.progress.pendingGames(ProgressOwner.guest()), isEmpty);
  });

  test(
    'should_record_the_score_for_the_account_when_it_discards_its_game',
    () async {
      await api.givenSignedInAs('alice');
      final score = await api.givenALinesGameLeftWithItsScore();

      await api.whenPlayerStarts('hexa-lines');

      expect(await api.bestScoreOf('hexa-lines', account: 'alice'), score);
      expect(await api.bestScoreOf('hexa-lines'), ApplyMoveTestApi.noScore);
    },
  );

  test(
    'should_record_nothing_when_an_account_starts_over_the_game_of_the_guest',
    () async {
      await api.givenALinesGameLeftWithItsScore();
      await api.givenSignedInAs('alice');

      await api.whenPlayerStarts('hexa-lines');

      expect(
        await api.bestScoreOf('hexa-lines', account: 'alice'),
        ApplyMoveTestApi.noScore,
      );
      expect(await api.bestScoreOf('hexa-lines'), ApplyMoveTestApi.noScore);
    },
  );

  test('should_record_nothing_when_the_player_only_leaves_the_game', () async {
    await api.givenALinesLineCleared();

    await api.leaveGame.execute();

    expect(await api.bestScoreOf('hexa-lines'), ApplyMoveTestApi.noScore);
  });

  test('should_record_nothing_when_a_level_in_progress_is_discarded', () async {
    await api.givenPlayedAndLeft('hexa-sort', levelId: 'hexa-sort-001');

    await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-001');

    final records = await api.progress.allOf(
      ProgressOwner.guest(),
      'hexa-sort',
    );
    expect(records, isEmpty);
  });

  test('should_start_a_new_game_when_the_saved_one_cannot_be_read', () async {
    await api.savedGames.save(ProgressOwner.guest(), (
      gameId: 'hexa-lines',
      levelId: '',
      payload: 'unreadable',
    ));

    final started = await api.whenPlayerStarts('hexa-lines');

    api.thenPlaying(started, 'hexa-lines');
    expect(await api.bestScoreOf('hexa-lines'), ApplyMoveTestApi.noScore);
  });
}
