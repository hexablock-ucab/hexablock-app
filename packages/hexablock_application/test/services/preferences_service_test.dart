import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/change_preferences_test_api.dart';

void main() {
  test('should_mute_the_music_when_it_is_switched_off', () async {
    final preferences = ChangePreferencesTestApi().givenStoredPreferences(
      musicOn: true,
    );

    await preferences.whenThePlayerSwitchesTheMusic(on: false);

    preferences.thenTheMusicIs(on: false);
  });

  test('should_keep_the_language_when_the_player_picks_another_one', () async {
    final preferences = ChangePreferencesTestApi().givenStoredPreferences(
      language: Language.es,
    );

    await preferences.whenThePlayerPicksTheLanguage(Language.en);

    preferences.thenTheStoredLanguageIs(Language.en);
  });

  test(
    'should_apply_the_stored_sound_when_the_app_reads_the_preferences',
    () async {
      final preferences = ChangePreferencesTestApi().givenStoredPreferences(
        musicOn: false,
      );

      final read = await preferences.whenTheAppReadsThePreferences();

      expect(read.musicOn, isFalse);
      preferences.thenTheMusicIs(on: false);
    },
  );
}
