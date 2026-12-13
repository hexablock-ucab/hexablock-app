import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The entry of the games without levels (FR-16, FR-17, spec 6.7).
void main() {
  testWidgets('should_offer_to_play_and_how_to_play_when_no_game_is_saved', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheAppIsOpen();

    await app.whenThePlayerTapsTheCardOf('hexa-lines');

    app
      ..thenTheGameEntryIsShown()
      ..thenPlayAndHowToPlayAreOffered()
      ..thenNoGameScreenIsShown();
  });

  testWidgets('should_start_the_game_when_the_player_taps_play', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheAppIsOpen();
    await app.whenThePlayerTapsTheCardOf('hexa-merge');

    await app.whenThePlayerTapsPlayOnTheEntry();

    app.thenTheGameScreenIsShown();
  });

  testWidgets('should_offer_to_continue_or_start_again_when_a_game_is_saved', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenAHexaLinesGameWasQuit();

    await app.whenThePlayerTapsTheCardOf('hexa-lines');

    app
      ..thenTheGameEntryIsShown()
      ..thenContinueAndNewGameAreOffered();
  });
}
