import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

// The loading screen before the home screen (spec 6.8).
void main() {
  Duration ms(int value) => Duration(milliseconds: value);

  testWidgets('should_show_the_loading_screen_when_the_app_opens', (
    tester,
  ) async {
    final app = AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheLoadingScreen();

    await app.whenThePlayerStartsTheAppWithoutWaiting();
    await app.whenTimePasses(ms(600));

    app.thenTheLoadingScreenIsShown();
    await app.whenTheGameSettles();
  });

  testWidgets('should_go_home_when_the_loading_screen_ends', (tester) async {
    final app = AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheLoadingScreen();

    await app.whenThePlayerStartsTheAppWithoutWaiting();
    await app.whenTimePasses(ms(1700));

    app.thenTheHomeScreenIsShown();
  });

  Future<void> expectTheLoadingScreenIn(
    WidgetTester tester,
    ThemeChoice choice, {
    required Brightness phone,
    required Brightness shown,
  }) async {
    final app = AppTestApi(tester)
        .givenSavedPreferences(theme: choice)
        .givenAPhoneIn(phone)
        .givenTheLoadingScreen();

    await app.whenThePlayerStartsTheAppWithoutWaiting();

    app.thenTheLoadingScreenUses(shown);
    await app.whenTheGameSettles();
  }

  testWidgets('should_load_in_dark_when_the_dark_theme_is_chosen', (
    tester,
  ) async {
    await expectTheLoadingScreenIn(
      tester,
      ThemeChoice.dark,
      phone: Brightness.light,
      shown: Brightness.dark,
    );
  });

  testWidgets('should_load_in_light_when_the_light_theme_is_chosen', (
    tester,
  ) async {
    await expectTheLoadingScreenIn(
      tester,
      ThemeChoice.light,
      phone: Brightness.dark,
      shown: Brightness.light,
    );
  });
}
