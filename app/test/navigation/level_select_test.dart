import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// Level locking on the level select (assignment §3.6, C-25, FR-02).
void main() {
  testWidgets(
    'should_stay_on_the_level_select_when_the_player_taps_a_locked_level',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheLevelSelectIsOpen('hexa-fit');

      await app.whenThePlayerPicksTheLevel(2);

      app
        ..thenNoGameScreenIsShown()
        ..thenTheLevelSelectIsShown();
    },
  );

  testWidgets('should_open_the_game_when_the_player_taps_an_unlocked_level', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheLevelSelectIsOpen('hexa-fit');

    await app.whenThePlayerPicksTheLevel(1);

    app
      ..thenTheGameScreenIsShown()
      ..thenTheLevelIsOpen(1);
  });
}
