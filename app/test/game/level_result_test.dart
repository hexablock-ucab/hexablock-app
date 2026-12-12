import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// Victory and defeat of a level game (assignment §3.6, C-25, FR-06, FR-07).
void main() {
  testWidgets(
    'should_show_the_victory_panel_when_the_player_covers_the_hexa_fit_figure',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelIsOpen('hexa-fit', 1);

      await app.whenThePlayerPlaysTheSolutionOf('hexa-fit', 1);

      app.thenTheVictoryPanelIsShown();
    },
  );

  testWidgets(
    'should_wait_for_the_wave_before_the_result_when_the_figure_is_completed',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelIsOpen('hexa-fit', 1);

      await app.whenTheLastFitPieceIsPlacedAnd(
        const Duration(milliseconds: 400),
      );

      app.thenNoResultIsShownYet();
    },
  );

  testWidgets(
    'should_tell_the_moves_and_the_time_against_their_pars_when_the_fit_level_is_won',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAPhoneOf(360, 640)
          .givenTheLevelIsOpen('hexa-fit', 1);

      await app.whenThePlayerPlaysTheSolutionOf('hexa-fit', 1);

      app
        ..thenTheResultReads(
          titleKey: 'winTitle',
          leadKey: 'winFitLead',
          rows: {'resultMoves': '4 · par 5', 'resultTime': '0:00 · par 0:30'},
        )
        ..thenNothingOverflows();
    },
  );

  testWidgets('should_tell_the_missing_blocks_when_the_sort_level_is_lost', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenReducedMotion()
        .givenAnUnwinnableSortLevel()
        .givenTheLevelIsOpen('hexa-sort', 1);

    await app.whenThePlayerFillsTheBoard();

    app.thenTheResultReads(
      titleKey: 'sortLoseTitle',
      leadKey: 'sortLoseLeadMany',
      leadArgs: {'n': 99},
      rows: {'resultMoves': '9', 'resultBlocks': '0 / 99'},
    );
  });

  testWidgets(
    'should_open_the_next_level_when_the_player_takes_it_after_a_victory',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheFirstFitLevelIsWon();

      await app.whenThePlayerPlaysTheNextLevel();

      app
        ..thenTheLevelIsBeingPlayed()
        ..thenTheLevelIsOpen(2);
    },
  );

  testWidgets(
    'should_show_the_defeat_panel_with_retry_when_the_sort_board_fills_up',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAnUnwinnableSortLevel()
          .givenTheLevelIsOpen('hexa-sort', 1);

      await app.whenThePlayerFillsTheBoard();

      app.thenTheDefeatPanelIsShown();
    },
  );

  testWidgets(
    'should_play_the_level_again_when_the_player_retries_after_a_defeat',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheSortLevelIsLost();

      await app.whenThePlayerRetries();

      app
        ..thenTheLevelIsBeingPlayed()
        ..thenTheStatShows('hudMoves', '0');
    },
  );
}
