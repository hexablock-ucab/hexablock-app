import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

// Level selection and locking (assignment §3.6, C-25, FR-02, FR-08, FR-16).
void main() {
  testWidgets(
    'should_select_the_level_without_opening_it_when_the_player_taps_it',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelSelectIsOpen('hexa-fit');
      await app.whenThePlayerPicksTheLevel(2);

      await app.whenThePlayerPicksTheLevel(1);

      app
        ..thenNoGameScreenIsShown()
        ..thenTheSelectedLevelIs(1);
    },
  );

  testWidgets('should_open_the_selected_level_when_the_player_taps_play', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheLevelSelectIsOpen('hexa-fit');

    await app.whenThePlayerTapsPlayOnTheLevels();

    app
      ..thenTheGameScreenIsShown()
      ..thenTheLevelIsOpen(1);
  });

  testWidgets(
    'should_open_the_level_when_the_player_taps_the_selected_one_again',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelSelectIsOpen('hexa-fit');

      await app.whenThePlayerPicksTheLevel(1);

      app.thenTheGameScreenIsShown();
    },
  );

  testWidgets('should_not_play_the_level_when_it_is_locked', (tester) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheLevelSelectIsOpen('hexa-fit');

    await app.whenThePlayerPicksTheLevel(2);
    await app.whenThePlayerPicksTheLevel(2);
    await app.whenThePlayerTapsPlayOnTheLevels();

    app
      ..thenNoGameScreenIsShown()
      ..thenTheLevelIsAnnouncedLocked(2, after: 1);
  });

  testWidgets(
    'should_offer_to_continue_or_start_again_when_the_level_has_a_saved_game',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelIsOpen('hexa-sort', 1);
      await app.whenThePlayerFillsTheFirstCell();

      await app.whenThePlayerLeavesTheGame();

      app
        ..thenTheSelectedLevelIs(1)
        ..thenContinueAndNewGameAreOffered();
    },
  );

  testWidgets('should_fit_a_small_phone_when_the_levels_are_in_spanish', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenSavedPreferences(language: Language.es)
        .givenAPhoneOf(360, 640)
        .givenTheLevelSelectIsOpen('hexa-fit');

    await app.whenThePlayerPicksTheLevel(2);

    app.thenTheLevelSelectIsShown();
  });

  testWidgets('should_fit_a_small_phone_when_the_levels_are_in_english', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenSavedPreferences(language: Language.en)
        .givenAPhoneOf(360, 640)
        .givenTheLevelSelectIsOpen('hexa-fit');

    await app.whenThePlayerPicksTheLevel(2);

    app.thenTheLevelSelectIsShown();
  });
}
