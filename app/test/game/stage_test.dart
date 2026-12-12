import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The piece of three cells in slot 0 of the first Hexa Fit level.
const _fitPiece = [
  [0, 0],
  [1, -1],
  [0, -1],
];

void main() {
  testWidgets('should_leave_the_slot_empty_when_its_stack_goes_to_the_board', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-sort');
    await app.whenThePlayerPicksTheLevel(1);
    final slots = app.whereTheTraySlotsAre();

    await app.whenThePlayerDragsTrayPieceToCell(0, const [0, 0]);

    app
      ..thenTrayPieceIsGone(0)
      ..thenTheTraySlotsAre(slots);
  });

  testWidgets('should_draw_only_the_moving_layer_when_tiles_fly', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenASortLevelOfTwoStacks()
        .givenTheLevelIsOpen('hexa-sort', 1);

    await app.whenTwoStacksMeet();

    app.thenOnlyTheTilesWereDrawnInFlight();
  });

  testWidgets('should_lift_the_piece_when_the_finger_lands_on_it', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-lines');

    final finger = await app.whenThePlayerPressesTrayPiece(1);

    app.thenDraggedPieceOverlayIsShown();
    await finger.up();
    await tester.pumpAndSettle();
    app
      ..thenDraggedPieceOverlayIsGone()
      ..thenTrayPieceIsShown(1);
  });

  testWidgets('should_slide_before_the_finger_lifts_when_the_swipe_is_long', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-merge');

    await app.whenThePlayerSwipesWithoutLiftingTheFinger();

    app.thenUndoIsEnabled();
    await app.whenThePlayerLiftsTheFinger();
  });

  testWidgets('should_fly_the_piece_to_its_slot_when_its_placement_is_undone', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-fit');
    await app.whenThePlayerPicksTheLevel(1);
    await app.whenThePlayerDragsTrayPieceToCell(0, const [
      0,
      -1,
    ], pieceCells: _fitPiece);

    await app.whenThePlayerTapsUndoAnd(const Duration(milliseconds: 100));

    app.thenOnePieceFliesBetweenTheBoardAndItsSlot();
    await tester.pumpAndSettle();
    app
      ..thenNoPieceFlies()
      ..thenPieceRotationIsEnabled(0);
  });

  testWidgets('should_float_the_points_and_roll_the_score_when_a_piece_lands', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-lines');
    final cells = app.howManyCellsHasTrayPiece(0);

    await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
      0,
      const Duration(milliseconds: 160),
    );

    app.thenThePointsFloat('+$cells');
    await tester.pumpAndSettle();
    app
      ..thenNoPointsFloat()
      ..thenTheStatShows('hudScore', '$cells');
  });

  testWidgets(
    'should_keep_the_score_until_the_orb_arrives_when_a_swipe_merges',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-merge');

      await app.whenThePlayerSwipesUntilAnOrbFlies();

      app.thenTheScoreIsStillTheOneBefore();
      await tester.pumpAndSettle();
      app.thenTheScoreIsTheOneOfTheGame();
    },
  );
}
