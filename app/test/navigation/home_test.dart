import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The Ónix home (spec §6.1, §6.2; FR-01, FR-19, NFR-07b, NFR-07d): the
// header, Continue, the carousel of games and its dots.
void main() {
  testWidgets(
    'should_offer_continue_and_a_play_button_per_game_when_a_saved_game_exists_on_a_small_phone',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAPhoneOf(360, 640)
          .givenAHexaLinesGameWasPlayed();

      await app.whenThePlayerPausesAndQuits();

      app.thenTheContinueCardSays('Hexa Lines · partida guardada');
      await app.thenEveryGameHasAPlayButtonInOrder();
      app.thenTheHomeButtonsAreLargeEnough();
      app.thenNothingOverflows();
    },
  );

  testWidgets('should_open_the_game_when_the_player_taps_play_on_its_card', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenAPhoneOf(360, 640)
        .givenTheAppIsOpen();

    await app.whenThePlayerPlays('hexa-merge');
    await app.whenThePlayerTapsPlayOnTheEntry();

    app.thenTheGameScreenIsShown();
  });

  testWidgets(
    'should_move_the_active_dot_when_the_player_swipes_the_carousel',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAPhoneOf(390, 844)
          .givenTheAppIsOpen();

      await app.whenThePlayerSwipesTheCarousel();

      app.thenTheActiveDotIs(1);
    },
  );

  testWidgets('should_hide_continue_when_no_game_was_played', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();

    await app.whenThePlayerStartsTheApp();

    app.thenContinueIsHidden();
  });

  // The games are read after the first frame, when the carousel is built.
  testWidgets('should_rest_a_card_in_the_centre_when_the_player_swipes', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenAPhoneOf(360, 640)
        .givenTheAppIsOpen();

    await app.whenThePlayerSwipesTheCarousel();

    app.thenTheCardIsCentred('hexa-fit');
  });
}
