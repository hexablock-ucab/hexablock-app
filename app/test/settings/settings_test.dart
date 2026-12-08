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

  testWidgets('should_fit_360_by_780_when_the_screens_are_in_spanish', (
    tester,
  ) async {
    final app = AppTestApi(tester)
        .givenASmallPhone()
        .givenSavedPreferences(language: Language.es);

    await _openHomeAndSettings(app);

    app.thenNothingOverflows();
  });

  testWidgets('should_fit_360_by_780_when_the_screens_are_in_english', (
    tester,
  ) async {
    final app = AppTestApi(tester)
        .givenASmallPhone()
        .givenSavedPreferences(language: Language.en);

    await _openHomeAndSettings(app);

    app.thenNothingOverflows();
  });
}

Future<void> _openHomeAndSettings(AppTestApi app) async {
  await app.whenThePlayerStartsTheApp();
  app.thenNothingOverflows();
  app.thenTheSettingsButtonIsLargeEnough();
  await app.whenThePlayerOpensTheSettings();
}
