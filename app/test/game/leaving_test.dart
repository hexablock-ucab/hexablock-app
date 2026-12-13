import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// What a game does when the player leaves it, or the app, and comes back.
void main() {
  testWidgets(
    'should_go_on_where_it_was_when_the_player_comes_back_to_a_cascade',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenASortLevelOfTwoStacks(goal: 2)
          .givenTheLevelIsOpen('hexa-sort', 1);

      await app.whenThePlayerLeavesTheAppDuringACascade();

      app.thenThePlayerHearsAtMost(1);
      await tester.pumpAndSettle();
      app
        ..thenThePlayerHearsInOrder(['land_02', 'pop_s0_00', 'bloom', 'orb'])
        ..thenTheStatShows('hudScore', '100');
    },
  );

  testWidgets(
    'should_keep_the_board_until_the_screen_is_gone_when_the_player_leaves',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheGameIsOpen('hexa-lines');

      await app.whenThePlayerLeavesTheGameAnd(const Duration(milliseconds: 64));

      app.thenTheBoardIsShown();
      await tester.pumpAndSettle();
      app.thenNoGameScreenIsShown();
    },
  );
}
