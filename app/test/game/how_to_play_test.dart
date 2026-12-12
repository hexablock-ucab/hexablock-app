import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_show_how_to_play_with_the_paused_clock_when_the_player_asks_on_the_fit_levels',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');

      await app.whenThePlayerOpensHowToPlay();

      app.thenHowToPlayIsShown(clock: true);
    },
  );

  testWidgets(
    'should_show_how_to_play_without_a_clock_when_the_player_asks_on_the_sort_levels',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-sort');

      await app.whenThePlayerOpensHowToPlay();

      app.thenHowToPlayIsShown(clock: false);
    },
  );

  testWidgets('should_show_how_to_play_when_the_player_opens_an_endless_game', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-lines');

    await app.whenThePlayerPausesAndOpensHowToPlay();

    app.thenHowToPlayIsShown(clock: false);
  });

  testWidgets(
    'should_name_the_pars_of_the_level_when_the_player_asks_how_to_play_fit',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelIsOpen('hexa-fit', 1);

      await app.whenThePlayerPausesAndOpensHowToPlay();

      app.thenHowToPlayReads(
        Language.es,
        headings: ['howToGoal', 'howToControls', 'howToStarsHeading'],
        endKey: 'howToFitStarsOfLevel',
        args: {'moves': 5, 'time': '0:30'},
      );
    },
  );

  testWidgets(
    'should_read_in_english_when_the_player_picks_it_in_how_to_play',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheGameIsOpen('hexa-merge');
      await app.whenThePlayerPausesAndOpensHowToPlay();

      await app.whenThePlayerReadsHowToPlayIn(Language.en);

      app
        ..thenHowToPlayReads(
          Language.en,
          headings: ['howToGoal', 'howToControls', 'howToEnd'],
          endKey: 'howToMergeStep3',
        )
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_return_to_the_pause_menu_when_the_player_closes_how_to_play',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPausesAndOpensHowToPlay();

      await app.whenThePlayerClosesHowToPlay();

      app
        ..thenHowToPlayIsClosed()
        ..thenThePauseMenuIsShown();
    },
  );

  testWidgets(
    'should_open_how_to_play_by_itself_when_the_player_starts_a_level_for_the_first_time',
    (tester) async {
      final app = AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAPlayerNewToTheGames();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');

      await app.whenThePlayerPicksTheLevel(1);

      app.thenHowToPlayIsShown(clock: true);
    },
  );

  testWidgets(
    'should_not_open_how_to_play_again_when_the_player_starts_the_game_a_second_time',
    (tester) async {
      final app = AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAPlayerNewToTheGames();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerClosesHowToPlay();
      await app.whenThePlayerPausesAndQuits();

      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerStartsANewGame();

      app
        ..thenTheGameScreenIsShown()
        ..thenHowToPlayIsClosed();
    },
  );
}
