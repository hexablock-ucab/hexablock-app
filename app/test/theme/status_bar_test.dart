import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

// The icons of the status bar follow the theme chosen in the app, not the one
// of the phone.
void main() {
  Brightness themeOf(ThemeChoice choice) =>
      choice == ThemeChoice.light ? Brightness.light : Brightness.dark;

  Brightness other(ThemeChoice choice) =>
      choice == ThemeChoice.light ? Brightness.dark : Brightness.light;

  /// The app with [choice] on a phone in the other brightness.
  AppTestApi appIn(WidgetTester tester, ThemeChoice choice) =>
      AppTestApi(tester)
          .givenSavedPreferences(theme: choice)
          .givenAPhoneIn(other(choice))
          .givenTheStatusBarReadableOver(other(choice));

  for (final choice in [ThemeChoice.light, ThemeChoice.dark]) {
    group(choice.name, () {
      testWidgets('should_read_the_status_bar_when_the_home_is_shown', (
        tester,
      ) async {
        final app = appIn(tester, choice);

        await app.whenThePlayerStartsTheApp();

        app.thenTheStatusBarIsReadableOver(themeOf(choice));
      });

      testWidgets('should_read_the_status_bar_when_the_ranking_is_shown', (
        tester,
      ) async {
        final app = appIn(tester, choice);
        await app.whenThePlayerStartsTheApp();

        await app.whenThePlayerOpensTheLeaderboard();

        app.thenTheStatusBarIsReadableOver(themeOf(choice));
      });

      testWidgets('should_read_the_status_bar_when_back_from_the_ranking', (
        tester,
      ) async {
        final app = appIn(tester, choice);
        await app.whenThePlayerStartsTheApp();
        await app.whenThePlayerOpensTheLeaderboard();

        await app.whenThePlayerGoesBack();

        app.thenTheStatusBarIsReadableOver(themeOf(choice));
      });

      testWidgets('should_read_the_status_bar_when_a_game_is_shown', (
        tester,
      ) async {
        final app = await appIn(
          tester,
          choice,
        ).givenTheGameIsOpen('hexa-lines');

        app.thenTheStatusBarIsReadableOver(themeOf(choice));
      });

      testWidgets('should_read_the_status_bar_when_the_app_is_loading', (
        tester,
      ) async {
        final app = appIn(tester, choice).givenTheLoadingScreen();

        await app.whenThePlayerStartsTheAppWithoutWaiting();
        await tester.pump();

        app.thenTheStatusBarIsReadableOver(themeOf(choice));
        await app.whenTheGameSettles();
      });
    });
  }
}
