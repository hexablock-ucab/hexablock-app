import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets('should_show_the_stack_already_lifted_when_motion_is_reduced', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenReducedMotion().givenTheLevelIsOpen('hexa-sort', 1);

    final finger = await app.whenThePlayerPressesTrayPiece(1);

    app.thenTheHeldPieceIsFullyLifted();
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'should_count_the_piece_at_once_when_it_is_dropped_with_reduced_motion',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenReducedMotion().givenTheGameIsOpen('hexa-lines');
      final cells = app.howManyCellsHasTrayPiece(0);

      await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
        0,
        const Duration(milliseconds: 32),
      );

      app
        ..thenDraggedPieceOverlayIsGone()
        ..thenTrayPieceIsGone(0)
        ..thenTheStatShows('hudScore', '$cells');
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'should_fade_the_piece_into_its_slot_when_it_returns_with_reduced_motion',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenReducedMotion().givenTheLevelIsOpen('hexa-fit', 1);

      await app.whenThePlayerDropsTrayPieceOffTheBoardAnd(
        0,
        const Duration(milliseconds: 64),
      );

      app
        ..thenDraggedPieceOverlayIsGone()
        ..thenTrayPieceIsFadingIn(0);
      await tester.pumpAndSettle();
      app.thenTrayPieceIsShown(0);
    },
  );

  testWidgets(
    'should_change_the_score_without_orbs_when_a_swipe_merges_with_reduced_motion',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenReducedMotion().givenTheGameIsOpen('hexa-merge');

      final orbs = await app.whenThePlayerSwipesUntilTheScoreChanges();

      expect(orbs, 0);
      app.thenTheScoreIsTheOneOfTheGame();
    },
  );
}
