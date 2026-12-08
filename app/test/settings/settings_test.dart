import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets('should_show_and_keep_english_when_the_player_picks_it', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenSavedPreferences(language: Language.es);
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheSettings();

    await app.whenThePlayerPicksTheLanguage('en');

    await app.thenTheSettingsAreIn(Language.en);
  });

  testWidgets('should_keep_the_light_theme_when_the_player_picks_it', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheSettings();

    await app.whenThePlayerPicksTheLightTheme();

    await app.thenTheLightThemeIsStored();
  });

  testWidgets(
    'should_follow_the_system_theme_when_the_app_starts_for_the_first_time',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();

      await app.whenThePlayerStartsTheApp();

      await app.thenTheSystemThemeIsStored();
    },
  );

  testWidgets('should_fit_360_by_780_when_the_home_screen_is_in_spanish', (
    tester,
  ) async {
    final app = AppTestApi(tester)
        .givenASmallPhone()
        .givenSavedPreferences(language: Language.es);

    await app.whenThePlayerStartsTheApp();

    app.thenNothingOverflows();
  });

  testWidgets('should_fit_360_by_780_when_the_home_screen_is_in_english', (
    tester,
  ) async {
    final app = AppTestApi(tester)
        .givenASmallPhone()
        .givenSavedPreferences(language: Language.en);

    await app.whenThePlayerStartsTheApp();

    app.thenNothingOverflows();
  });

  testWidgets(
    'should_offer_a_large_enough_settings_button_when_the_phone_is_small',
    (tester) async {
      final app = AppTestApi(tester)
          .givenASmallPhone()
          .givenSavedPreferences(language: Language.es);

      await app.whenThePlayerStartsTheApp();

      app.thenTheSettingsButtonIsLargeEnough();
    },
  );

  testWidgets('should_fit_360_by_780_when_the_settings_are_in_spanish', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenASmallPhone()
        .givenSavedPreferences(language: Language.es)
        .givenTheAppIsOpen();

    await app.whenThePlayerOpensTheSettings();

    app.thenNothingOverflows();
  });

  testWidgets('should_fit_360_by_780_when_the_settings_are_in_english', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenASmallPhone()
        .givenSavedPreferences(language: Language.en)
        .givenTheAppIsOpen();

    await app.whenThePlayerOpensTheSettings();

    app.thenNothingOverflows();
  });
}
