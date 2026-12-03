import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/preferences_test_api.dart';

void main() {
  test('should_use_the_phone_language_and_the_system_theme_when_the_app_starts_for_the_first_time', () async {
    final app = PreferencesTestApi().givenThePhoneLanguage('en');

    await app.whenTheAppReadsThePreferences();

    app
      ..thenTheAppReads(
        language: Language.en,
        theme: ThemeChoice.system,
        musicOn: true,
      )
      ..thenTheStoredLanguageIs(Language.en)
      ..thenTheMusicIs(on: true);
  });

  test(
    'should_use_spanish_when_the_phone_language_is_neither_spanish_nor_english',
    () async {
      final app = PreferencesTestApi().givenThePhoneLanguage('fr');

      await app.whenTheAppReadsThePreferences();

      app.thenTheAppReads(
        language: Language.es,
        theme: ThemeChoice.system,
        musicOn: true,
      );
    },
  );

  test('should_keep_the_music_muted_when_the_app_starts_again', () async {
    final app = PreferencesTestApi().givenStoredPreferences(musicOn: false);

    await app.whenTheAppReadsThePreferences();

    app.thenTheMusicIs(on: false);
  });

  test('should_mute_at_once_when_the_player_switches_the_music_off', () async {
    final app = PreferencesTestApi().givenStoredPreferences(musicOn: true);

    await app.whenThePlayerSwitchesTheMusic(on: false);

    app.thenTheMusicIs(on: false);
  });

  test(
    'should_store_the_language_and_the_theme_when_the_player_picks_them',
    () async {
      final app = PreferencesTestApi().givenStoredPreferences();

      await app.whenThePlayerPicksTheLanguage(Language.en);
      await app.whenThePlayerPicksTheTheme(ThemeChoice.light);

      app
        ..thenTheStoredLanguageIs(Language.en)
        ..thenTheStoredThemeIs(ThemeChoice.light);
    },
  );

  test('should_change_one_value_only_when_a_copy_is_asked_for', () {
    final first = Preferences.firstLaunch('es');

    final copy = first.withEffects(true).withTileSymbols(false);

    expect(copy, first);
    expect(copy.hashCode, first.hashCode);
    expect(first.withTheme(ThemeChoice.dark), isNot(first));
  });
}
