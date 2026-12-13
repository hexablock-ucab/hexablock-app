import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The pause sheet (spec §6.5, CU-03).
void main() {
  testWidgets('should_offer_every_option_and_switch_when_the_player_pauses', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenAPhoneOf(360, 640)
        .givenTheLevelIsOpen('hexa-fit', 1);

    await app.whenThePlayerPauses();

    app
      ..thenThePauseSheetIsComplete()
      ..thenTheBoardIsHidden()
      ..thenNothingOverflows();
  });

  testWidgets(
    'should_remember_the_vibration_off_when_the_player_flips_its_switch',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheGameIsOpen('hexa-lines');
      await app.whenThePlayerPauses();

      await app.whenThePlayerFlipsTheVibration();

      app.thenThePauseMenuIsShown();
      await app.thenTheVibrationIsStored(on: false);
    },
  );
}
