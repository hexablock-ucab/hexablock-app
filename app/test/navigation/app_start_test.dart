import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// Navigation among screens (assignment §3.6, C-25). Later screens add their
// own stories here.
void main() {
  testWidgets(
    'should_land_on_the_home_screen_when_the_player_starts_a_fresh_installation',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();

      await app.whenThePlayerStartsTheApp();

      app.thenTheHomeScreenIsShown();
      await app.thenEveryGameHasACard();
    },
  );

  testWidgets('should_open_the_settings_when_the_player_taps_settings', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheAppIsOpen();

    await app.whenThePlayerOpensTheSettings();

    app.thenTheSettingsScreenIsShown();
  });

  testWidgets(
    'should_come_back_home_when_the_player_goes_back_from_the_settings',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheSettingsAreOpen();

      await app.whenThePlayerGoesBack();

      app.thenTheHomeScreenIsShown();
    },
  );

  testWidgets('should_open_the_game_when_the_player_taps_its_card', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();

    await app.whenThePlayerOpensTheGame('hexa-lines');

    app.thenTheGameScreenIsShown();
  });
}
