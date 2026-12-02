import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/shared_preferences_repository.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'should_use_the_device_language_and_theme_when_nothing_is_stored',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SharedPreferencesRepository(
        deviceLanguage: Language.en,
        deviceDark: false,
      );

      final preferences = await repository.load();

      expect(
        preferences,
        const Preferences.firstLaunch(language: Language.en, darkTheme: false),
      );
    },
  );

  test(
    'should_give_back_the_saved_preferences_when_the_app_starts_again',
    () async {
      SharedPreferences.setMockInitialValues({});
      final saved = const Preferences.firstLaunch(
        language: Language.es,
        darkTheme: true,
      ).copyWith(musicOn: false, language: Language.en, tileSymbols: true);
      await SharedPreferencesRepository(
        deviceLanguage: Language.es,
        deviceDark: true,
      ).save(saved);

      final restarted = await SharedPreferencesRepository(
        deviceLanguage: Language.es,
        deviceDark: true,
      ).load();

      expect(restarted, saved);
    },
  );
}
