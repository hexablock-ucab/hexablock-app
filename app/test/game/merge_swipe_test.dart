import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// What a swipe of Hexa Merge answers (FR-61, spec §7.5).
void main() {
  testWidgets('should_say_so_and_shake_the_board_when_nothing_moves', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheGameIsOpen('hexa-merge');

    await app.whenThePlayerSwipesWhereNothingMovesAnd(
      const Duration(milliseconds: 32),
    );

    app
      ..thenTheNoticeReads('Nada se mueve hacia ahí')
      ..thenTheBoardShakes();
    await tester.pumpAndSettle();
    app.thenTheBoardIsStill();
  });

  testWidgets('should_keep_the_board_still_when_motion_is_reduced', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenReducedMotion()
        .givenTheGameIsOpen('hexa-merge');

    await app.whenThePlayerSwipesWhereNothingMovesAnd(
      const Duration(milliseconds: 32),
    );

    app
      ..thenTheNoticeReads('Nada se mueve hacia ahí')
      ..thenTheBoardIsStill();
    await tester.pumpAndSettle();
  });

  testWidgets('should_play_the_second_swipe_when_the_tiles_still_slide', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheGameIsOpen('hexa-merge');

    await app.whenThePlayerSwipesAgainWhileTheTilesSlide();

    app.thenTheTilesMovedAgain();
    await tester.pumpAndSettle();
  });

  testWidgets('should_undo_the_swipe_when_its_tiles_still_slide', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheGameIsOpen('hexa-merge');

    await app.whenThePlayerUndoesWhileTheTilesSlide();

    app.thenTheTilesAreBack();
  });
}
