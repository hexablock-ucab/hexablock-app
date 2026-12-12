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

  test(
    'should_remember_the_how_to_play_as_seen_when_it_opened_by_itself',
    () async {
      final settings = await SettingsTestApi().givenTheSettingsScreenIsOpen();

      await settings.whenTheHowToPlayOfAGameIsShown('hexa-fit');

      await settings.thenTheHowToPlayIsRememberedAsSeen('hexa-fit');
    },
  );
}
