import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The progress of an account reaches a device that does not have it (FR-12).
void main() {
  testWidgets(
    'should_unlock_the_levels_of_the_account_when_the_device_holds_none',
    (tester) async {
      // A reinstall: the session outlives the data of the app.
      final app = AppTestApi(tester)
          .givenAnAccountThatCompleted('hexa-sort', levels: 8)
          .givenAKeptSession();
      await app.whenThePlayerStartsTheApp();

      await app.whenThePlayerOpensTheGame('hexa-sort');
      await app.whenThePlayerPicksTheLevel(9);

      // The next level is chosen already, so the tap starts it.
      app.thenTheLevelIsOpen(9);
    },
  );

  testWidgets(
    'should_refresh_the_level_select_when_the_progress_arrives_late',
    (tester) async {
      final app = AppTestApi(tester)
          .givenAnAccountThatCompleted('hexa-sort', levels: 8, reachable: false)
          .givenAKeptSession();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-sort');

      await app.whenTheConnectionReturns();
      await app.whenThePlayerPicksTheLevel(9);

      // The next level is chosen already, so the tap starts it.
      app.thenTheLevelIsOpen(9);
    },
  );
}
