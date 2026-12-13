import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The move that ends a game is stored before its animation starts, and the
// storage of a phone takes a while (FR-06, spec §7.2).
void main() {
  testWidgets(
    'should_keep_the_stacks_on_the_board_when_the_winning_move_is_being_stored',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenASortLevelOfTwoStacks()
          .givenTheLevelIsOpen('hexa-sort', 1);

      await app.whenTwoStacksMeet();

      app.thenTheStacksStayUntilTheBlockIsFull();
    },
  );
}
