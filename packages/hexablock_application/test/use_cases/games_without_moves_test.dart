import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/apply_move_test_api.dart';

/// A game without a move of the player is not a game in progress: nothing is
/// saved and there is nothing to continue (FR-16, FR-19).
void main() {
  late ApplyMoveTestApi api;

  setUp(() => api = ApplyMoveTestApi());

  test(
    'should_offer_no_saved_game_when_an_endless_game_is_left_without_a_move',
    () async {
      await api.whenPlayerStarts('hexa-lines');

      await api.leaveGame.execute();

      expect(await api.whenPlayerSeesASavedGame('hexa-lines'), isFalse);
    },
  );

  test(
    'should_offer_no_saved_game_when_a_level_is_left_without_a_move',
    () async {
      await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-001');

      await api.leaveGame.execute();

      expect(await api.whenPlayerSeesASavedGame('hexa-sort'), isFalse);
    },
  );

  test(
    'should_offer_no_saved_game_when_a_game_without_moves_is_paused',
    () async {
      await api.whenPlayerStarts('hexa-lines');

      await api.pauseGame.execute();

      expect(await api.whenPlayerSeesASavedGame('hexa-lines'), isFalse);
    },
  );

  test('should_offer_nothing_to_continue_when_the_first_game_is_left_without_a_move', () async {
    await api.whenPlayerStarts('hexa-lines');

    await api.leaveGame.execute();

    expect(await api.whenPlayerSeesTheGameToContinue(), isEmpty);
  });

  test(
    'should_keep_the_last_game_to_continue_when_another_is_left_without_a_move',
    () async {
      await api.givenPlayedAndLeft('hexa-merge');
      await api.whenPlayerStarts('hexa-lines');

      await api.leaveGame.execute();

      expect(await api.whenPlayerSeesTheGameToContinue(), 'hexa-merge');
    },
  );

  test(
    'should_offer_the_level_to_continue_when_its_first_game_is_won',
    () async {
      await api.givenASortLevelWon();

      final offered = await api.whenPlayerSeesTheGameToContinue();

      expect(offered, 'hexa-sort');
    },
  );

  test(
    'should_save_a_continued_game_again_when_it_is_left_without_a_new_move',
    () async {
      await api.givenPlayedAndLeft('hexa-lines');
      await api.whenPlayerContinues('hexa-lines');
      await api.savedGames.discard(ProgressOwner.guest(), 'hexa-lines');

      await api.leaveGame.execute();

      expect(await api.whenPlayerSeesASavedGame('hexa-lines'), isTrue);
    },
  );
}
