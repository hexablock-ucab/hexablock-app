import 'package:test/test.dart';

import '../support/apply_move_test_api.dart';

/// Saved games belong to whoever played them: one account or the guest
/// (FR-11, FR-16, FR-19; ADR-0009 §6).
void main() {
  late ApplyMoveTestApi api;

  setUp(() => api = ApplyMoveTestApi());

  test(
    'should_not_offer_the_saved_game_when_another_account_signs_in',
    () async {
      await api.givenSignedInAs('alice');
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedOut();
      await api.givenSignedInAs('bob');

      final offered = await api.whenPlayerSeesASavedGame('hexa-lines');

      expect(offered, isFalse);
    },
  );

  test(
    'should_not_continue_the_last_game_of_another_account_when_it_signs_in',
    () async {
      await api.givenSignedInAs('alice');
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedInAs('bob');

      final games = await api.listGames.execute();

      expect(games.where((game) => game.isLastPlayed), isEmpty);
    },
  );

  test(
    'should_not_mark_a_saved_level_when_another_account_opens_the_levels',
    () async {
      await api.givenSignedInAs('alice');
      await api.givenPlayedAndLeft('hexa-fit', levelId: 'hexa-fit-001');
      await api.givenSignedInAs('bob');

      final levels = await api.listLevels.execute('hexa-fit');

      expect(levels.where((level) => level.hasSavedGame), isEmpty);
    },
  );

  test(
    'should_offer_its_own_saved_game_when_an_account_signs_in_again',
    () async {
      await api.givenSignedInAs('alice');
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedInAs('bob');
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedInAs('alice');

      final offered = await api.whenPlayerSeesASavedGame('hexa-lines');

      expect(offered, isTrue);
    },
  );

  test('should_keep_the_guest_game_apart_when_an_account_signs_in', () async {
    await api.givenPlayedAndLeft('hexa-lines');
    await api.givenSignedInAs('alice');

    final offered = await api.whenPlayerSeesASavedGame('hexa-lines');

    expect(offered, isFalse);
  });

  test(
    'should_offer_the_guest_game_again_when_the_account_signs_out',
    () async {
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedInAs('alice');
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedOut();

      final offered = await api.whenPlayerSeesASavedGame('hexa-lines');

      expect(offered, isTrue);
    },
  );

  test('should_save_for_whoever_started_the_game_when_the_account_changes_before_leaving', () async {
    await api.givenSignedInAs('alice');
    await api.whenPlayerStarts('hexa-lines');
    await api.givenSignedInAs('bob');

    await api.leaveGame.execute();

    await api.thenTheSavedGameBelongsTo('hexa-lines', 'alice');
    await api.thenHoldsNoSavedGame('hexa-lines', 'bob');
  });

  test('should_save_for_whoever_started_the_game_when_the_account_changes_before_pausing', () async {
    await api.givenSignedInAs('alice');
    await api.whenPlayerStarts('hexa-lines');
    await api.givenSignedInAs('bob');

    await api.pauseGame.execute();

    await api.thenTheSavedGameBelongsTo('hexa-lines', 'alice');
    await api.thenHoldsNoSavedGame('hexa-lines', 'bob');
  });

  test(
    'should_keep_another_accounts_saved_game_when_a_game_of_it_ends',
    () async {
      await api.givenSignedInAs('alice');
      await api.givenPlayedAndLeft('hexa-lines');
      await api.givenSignedInAs('bob');
      await api.givenALinesGameOnePieceFromTheEnd();
      await api.whenPlayerEndsTheLinesGame();
      await api.givenSignedInAs('alice');

      final offered = await api.whenPlayerSeesASavedGame('hexa-lines');

      expect(offered, isTrue);
    },
  );

  test('should_keep_the_saved_game_of_the_new_account_when_a_game_started_by_another_ends', () async {
    await api.givenSignedInAs('bob');
    await api.givenPlayedAndLeft('hexa-lines');
    await api.givenSignedInAs('alice');
    await api.givenALinesGameOnePieceFromTheEnd();
    await api.givenSignedInAs('bob');

    await api.whenPlayerEndsTheLinesGame();

    await api.thenTheSavedGameBelongsTo('hexa-lines', 'bob');
  });

  test(
    'should_start_a_new_game_when_only_another_account_has_one_saved',
    () async {
      await api.givenSignedInAs('alice');
      await api.givenALinesPiecePlaced();
      await api.leaveGame.execute();
      await api.givenSignedInAs('bob');

      await api.whenPlayerContinues('hexa-lines');

      api.thenTheBoardIsEmpty();
      await api.thenTheSavedGameBelongsTo('hexa-lines', 'alice');
    },
  );
}
