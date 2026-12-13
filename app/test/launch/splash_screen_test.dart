import 'package:flutter_test/flutter_test.dart';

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
}
