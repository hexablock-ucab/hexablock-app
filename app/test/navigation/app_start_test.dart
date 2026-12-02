import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// Navigation among screens (assignment §3.6, C-25): the player lands on the
// home screen. Later screens add their own stories here.
void main() {
  testWidgets(
    'should_land_on_the_home_screen_when_the_player_starts_a_fresh_installation',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();

      await app.whenThePlayerStartsTheApp();

      app.thenTheHomeScreenIsShown();
    },
  );
}
