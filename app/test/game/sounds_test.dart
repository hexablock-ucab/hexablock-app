import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets('should_hear_the_button_when_a_game_opens', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();

    await app.givenTheGameIsOpen('hexa-lines');

    app.thenThePlayerHearsInOrder(['click_002']);
  });

  testWidgets('should_hear_the_lift_and_the_drop_when_a_piece_lands', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    app.givenThePhoneIsStill();

    await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
      0,
      const Duration(milliseconds: 400),
    );

    app.thenThePlayerHears(['lift', 'drop']);
    await tester.pumpAndSettle();
  });

  testWidgets('should_hear_the_return_when_a_piece_goes_back_to_its_slot', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-sort', 1);
    app.givenThePhoneIsStill();

    await app.whenThePlayerDropsTrayPieceOffTheBoardAnd(
      0,
      const Duration(milliseconds: 64),
    );

    app.thenThePlayerHears(['lift', 'back']);
    await tester.pumpAndSettle();
  });

  testWidgets('should_hear_no_button_when_the_player_turns_and_undoes', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);
    app.givenThePhoneIsStill();

    await app.whenThePlayerRotatesPieceRight(0);
    await app.whenThePlayerTapsUndo();

    app.thenThePlayerHears(['tick_002', 'undo']);
  });

  testWidgets(
    'should_hear_the_wave_the_win_and_each_star_when_a_level_is_won',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();

      await app.givenTheFirstFitLevelIsWon();

      app.thenThePlayerHearsInOrder([
        'snap',
        'pop_s0_00',
        'pop_s0_01',
        'win',
        'star_1',
        'star_2',
        'star_3',
      ]);
    },
  );

  testWidgets('should_hear_the_switch_when_the_pause_turns_the_effects_on', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerPauses();
    await app.whenThePlayerFlipsTheEffects();
    app.givenThePhoneIsStill();

    await app.whenThePlayerFlipsTheEffects();

    app.thenThePlayerHears(['toggle_001']);
  });

  testWidgets('should_hear_the_switch_when_the_settings_turn_the_effects_on', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheSettingsAreOpen();
    await app.whenThePlayerFlipsTheEffects();
    app.givenThePhoneIsStill();

    await app.whenThePlayerFlipsTheEffects();

    app.thenThePlayerHears(['toggle_001']);
  });

  testWidgets('should_hear_the_switch_when_the_effects_go_off', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheSettingsAreOpen();
    app.givenThePhoneIsStill();

    await app.whenThePlayerFlipsTheEffects();

    app.thenThePlayerHears(['toggle_001']);
  });

  testWidgets('should_hear_the_slide_the_merge_and_the_new_tile_when_swiping', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-merge');
    app.givenThePhoneIsStill();

    await app.whenThePlayerSwipesUntilAnOrbFlies();
    await tester.pumpAndSettle();

    app.thenThePlayerHearsInOrder([
      'swish',
      startsWith('merge_'),
      'spawn',
      'orb',
    ]);
  });
}
