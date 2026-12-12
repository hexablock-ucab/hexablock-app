import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets('should_grow_and_fade_in_when_the_player_opens_a_screen', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheAppIsOpen();

    await app.whenThePlayerOpensTheSettingsAnd(
      const Duration(milliseconds: 48),
    );

    app.thenTheSettingsAreComingIn(growing: true);
    await tester.pumpAndSettle();
    app.thenTheSettingsFillTheScreen();
  });

  testWidgets('should_only_fade_in_when_a_screen_opens_with_reduced_motion', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenReducedMotion().givenTheAppIsOpen();

    await app.whenThePlayerOpensTheSettingsAnd(
      const Duration(milliseconds: 48),
    );

    app.thenTheSettingsAreComingIn(growing: false);
    await tester.pumpAndSettle();
    app.thenTheSettingsFillTheScreen();
  });
}
