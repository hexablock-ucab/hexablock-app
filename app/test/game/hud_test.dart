import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

// The HUD of each game (spec §6.3, §15 step 8): the bar of 52 and the row of
// figures, in Spanish and in English, on the smallest supported phone.
void main() {
  testWidgets(
    'should_show_the_sort_bar_blocks_score_moves_and_stars_when_a_sort_level_is_played_in_spanish',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.es)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-sort');

      app
        ..thenTheHudReads(
          Language.es,
          name: 'gameSort',
          level: 1,
          figures: ['hudBlocks', 'hudScore', 'hudMoves', 'hudStars'],
          undo: false,
          redo: false,
        )
        ..thenTheStarsInPlayAre(Language.es, 3)
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_sort_bar_blocks_score_moves_and_stars_when_a_sort_level_is_played_in_english',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.en)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-sort');

      app
        ..thenTheHudReads(
          Language.en,
          name: 'gameSort',
          level: 1,
          figures: ['hudBlocks', 'hudScore', 'hudMoves', 'hudStars'],
          undo: false,
          redo: false,
        )
        ..thenTheStarsInPlayAre(Language.en, 3)
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_fit_bar_with_undo_redo_moves_time_and_stars_when_a_fit_level_is_played_in_spanish',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.es)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-fit');

      app
        ..thenTheHudReads(
          Language.es,
          name: 'gameFit',
          level: 1,
          figures: ['hudMoves', 'hudTime', 'hudStars'],
          undo: true,
          redo: true,
        )
        ..thenTheStarsInPlayAre(Language.es, 3)
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_fit_bar_with_undo_redo_moves_time_and_stars_when_a_fit_level_is_played_in_english',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.en)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-fit');

      app
        ..thenTheHudReads(
          Language.en,
          name: 'gameFit',
          level: 1,
          figures: ['hudMoves', 'hudTime', 'hudStars'],
          undo: true,
          redo: true,
        )
        ..thenTheStarsInPlayAre(Language.en, 3)
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_lines_bar_score_best_and_streak_when_a_free_lines_game_is_played_in_spanish',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.es)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-lines');

      app
        ..thenTheHudReads(
          Language.es,
          name: 'gameLines',
          figures: ['hudScore', 'hudBest', 'hudStreak'],
          undo: false,
          redo: false,
        )
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_lines_bar_score_best_and_streak_when_a_free_lines_game_is_played_in_english',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.en)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-lines');

      app
        ..thenTheHudReads(
          Language.en,
          name: 'gameLines',
          figures: ['hudScore', 'hudBest', 'hudStreak'],
          undo: false,
          redo: false,
        )
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_merge_bar_with_undo_score_best_and_top_tile_when_a_merge_game_is_played_in_spanish',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.es)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-merge');

      app
        ..thenTheHudReads(
          Language.es,
          name: 'gameMerge',
          figures: ['hudScore', 'hudBest', 'hudHighest'],
          undo: true,
          redo: false,
        )
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_merge_bar_with_undo_score_best_and_top_tile_when_a_merge_game_is_played_in_english',
    (tester) async {
      final app = AppTestApi(tester)
          .givenSavedPreferences(language: Language.en)
          .givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();

      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-merge');

      app
        ..thenTheHudReads(
          Language.en,
          name: 'gameMerge',
          figures: ['hudScore', 'hudBest', 'hudHighest'],
          undo: true,
          redo: false,
        )
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_score_of_the_last_game_as_the_best_when_the_player_restarts',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenTheGameIsOpen('hexa-lines');
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();
      final score = app.scoreOfTheGame;

      await app.whenThePlayerPausesAndRestarts();

      app
        ..thenTheStatShows('hudScore', '0')
        ..thenTheStatShows('hudBest', score);
    },
  );

  testWidgets(
    'should_return_home_without_asking_and_keep_the_game_when_the_player_taps_back_to_home',
    (tester) async {
      final app = AppTestApi(tester).givenAPhoneOf(360, 640);
      await app.givenTheAppIsOpen();
      await app.whenThePlayerPlaysTheFirstLevelOf('hexa-lines');
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenThePlayerTapsBackToHome();

      app.thenTheHomeScreenIsShown();
      await app.thenASavedGameExistsFor('hexa-lines');
    },
  );
}
