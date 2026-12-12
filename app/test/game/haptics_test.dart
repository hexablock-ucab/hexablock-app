import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

const _selection = 'selectionClick';
const _light = 'lightImpact';
const _medium = 'mediumImpact';

void main() {
  testWidgets(
    'should_feel_the_lift_the_target_and_the_drop_when_a_piece_lands',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenTheGameIsOpen('hexa-lines');
      app.givenThePhoneIsStill();

      await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
        0,
        const Duration(milliseconds: 400),
      );

      app.thenThePlayerFeels([_selection, _selection, _medium]);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('should_feel_the_return_when_a_piece_goes_back_to_its_slot', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-sort', 1);
    app.givenThePhoneIsStill();

    await app.whenThePlayerDropsTrayPieceOffTheBoardAnd(
      0,
      const Duration(milliseconds: 64),
    );

    app.thenThePlayerFeels([_selection, _light]);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'should_feel_the_turn_and_the_undo_when_the_player_takes_it_back',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenTheLevelIsOpen('hexa-fit', 1);
      app.givenThePhoneIsStill();

      await app.whenThePlayerRotatesPieceRight(0);
      await app.whenThePlayerTapsUndo();

      app.thenThePlayerFeels([_selection, _selection]);
    },
  );

  testWidgets('should_feel_each_star_when_the_level_is_won', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();

    await app.givenTheFirstFitLevelIsWon();

    app.thenThePlayerFeelsAtTheEnd([_medium, _medium, _light, _light, _medium]);
  });

  testWidgets('should_feel_the_slide_the_merge_and_the_orb_when_tiles_merge', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-merge');
    app.givenThePhoneIsStill();

    await app.whenThePlayerSwipesUntilAnOrbFlies();
    await tester.pumpAndSettle();

    app.thenThePlayerFeelsAtTheEnd([_selection, _light, _light]);
  });

  testWidgets('should_feel_nothing_when_the_vibration_is_off', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app
        .givenSavedPreferences(hapticsOn: false)
        .givenTheGameIsOpen('hexa-lines');

    await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
      0,
      const Duration(milliseconds: 400),
    );

    app.thenThePlayerFeels(const []);
    await tester.pumpAndSettle();
  });
}
