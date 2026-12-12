import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

/// Accounts that share a phone keep their saved games apart (FR-11, FR-16,
/// FR-19; ADR-0009 §6).
void main() {
  testWidgets(
    'should_offer_no_saved_game_when_another_account_signs_in_on_the_same_phone',
    (tester) async {
      final app = AppTestApi(tester).givenABackendWithAccounts();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerSignsInAs('alice@example.com');
      await app.whenThePlayerLeavesALinesGameHalfway();
      await app.thenTheSavedBadgeIsShownFor('hexa-lines');
      await app.whenThePlayerSignsOut();

      await app.whenThePlayerSignsInAs('bob@example.com');

      app
        ..thenTheHomeScreenIsShown()
        ..thenContinueCardIsHidden();
      await app.thenTheSavedBadgeIsHiddenFor('hexa-lines');
    },
  );

  testWidgets(
    'should_offer_the_saved_game_again_when_its_account_signs_back_in',
    (tester) async {
      final app = AppTestApi(tester).givenABackendWithAccounts();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerSignsInAs('alice@example.com');
      await app.whenThePlayerLeavesALinesGameHalfway();
      await app.whenThePlayerSignsOut();
      await app.thenTheSavedBadgeIsHiddenFor('hexa-lines');

      await app.whenThePlayerSignsInAs('alice@example.com');

      app.thenContinueCardIsShown();
      await app.thenTheSavedBadgeIsShownFor('hexa-lines');
    },
  );
}
