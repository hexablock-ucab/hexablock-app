import 'package:test/test.dart';

import '../support/settings_test_api.dart';

void main() {
  test('should_show_and_store_english_when_the_player_picks_it', () async {
    final settings = await SettingsTestApi().givenTheSettingsScreenIsOpen();

    await settings.whenThePlayerPicksEnglish();

    await settings.thenEnglishIsShownAndStored();
  });

  test(
    'should_store_the_light_theme_and_the_symbols_when_the_player_picks_them',
    () async {
      final settings = await SettingsTestApi().givenTheSettingsScreenIsOpen();

      await settings.whenThePlayerPicksTheLightThemeWithSymbols();

      await settings.thenTheLightThemeWithSymbolsIsStored();
    },
  );
}
