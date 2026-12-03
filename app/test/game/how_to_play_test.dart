import 'package:flutter_test/flutter_test.dart';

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

    await app.whenThePlayerOpensHowToPlay();

    app.thenHowToPlayIsShown(clock: false);
  });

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
}
