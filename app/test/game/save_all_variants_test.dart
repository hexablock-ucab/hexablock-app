import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_keep_saved_games_across_variants_when_leaving_sort_playing_fit_and_returning',
    (tester) async {
      final app = AppTestApi(tester)
          .givenAFreshInstallation()
          .givenASmallPhone();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-sort');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();
      await app.whenThePlayerPausesAndQuits();
      await app.whenThePlayerGoesBack();
      await app.thenTheSavedBadgeIsShownFor('hexa-sort');

      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();
      await app.whenThePlayerPausesAndQuits();
      await app.whenThePlayerGoesBack();
      await app.thenTheSavedBadgeIsShownFor('hexa-sort');
      await app.thenTheSavedBadgeIsShownFor('hexa-fit');
      await app.thenTheSavedBadgeIsHiddenFor('hexa-lines');
      app.thenNothingOverflows();

      await app.whenThePlayerOpensTheGame('hexa-sort');
      app.thenLevelSelectContinueIsShown();
      await app.whenThePlayerContinuesTheSavedLevel();

      app
        ..thenTheGameScreenIsShown()
        ..thenTheStatShows('hudMoves', '1')
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_offer_continue_or_new_game_when_reopening_a_saved_endless_variant',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();
      await app.whenThePlayerPausesAndQuits();
      await app.thenTheSavedBadgeIsShownFor('hexa-lines');

      await app.whenThePlayerOpensTheGame('hexa-lines');
      app.thenTheResumeDialogIsShown();
      await app.whenThePlayerResumesTheSavedGame();
      app
        ..thenTheGameScreenIsShown()
        ..thenTheStatIsNot('hudScore', '0');

      await app.whenThePlayerPausesAndQuits();
      await app.whenThePlayerOpensTheGame('hexa-lines');
      app.thenTheResumeDialogIsShown();
      await app.whenThePlayerStartsANewGame();

      app
        ..thenTheGameScreenIsShown()
        ..thenTheStatShows('hudScore', '0');
    },
  );

  testWidgets(
    'should_restore_moves_and_undo_history_when_continuing_a_saved_fit_level',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();
      await app.whenThePlayerPausesAndQuits();

      await app.whenThePlayerPicksTheLevel(1);
      app.thenTheResumeDialogIsShown();
      await app.whenThePlayerResumesTheSavedGame();

      app
        ..thenTheGameScreenIsShown()
        ..thenTheStatShows('hudMoves', '1')
        ..thenUndoIsEnabled();
    },
  );

  testWidgets('should_offer_nothing_to_continue_when_a_game_had_no_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-lines');

    await app.whenThePlayerPausesAndQuits();

    app
      ..thenTheHomeScreenIsShown()
      ..thenContinueCardIsHidden();
    await app.thenTheSavedBadgeIsHiddenFor('hexa-lines');
  });

  testWidgets('should_save_the_game_when_the_browser_hides_the_app', (
    tester,
  ) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenTheLevelIsOpen('hexa-fit', 1);
    await app.whenThePlayerPicksTrayPiece(0);
    await app.whenThePlayerTapsTheMiddleOfTheBoard();

    await app.whenTheAppLifecycleChangesTo(AppLifecycleState.hidden);

    await app.thenASavedGameExistsFor('hexa-fit');
    await app.whenTheAppLifecycleChangesTo(AppLifecycleState.resumed);
  });

  testWidgets(
    'should_pause_and_save_on_background_and_resume_on_foreground_when_lifecycle_changes',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenTheAppLifecycleChangesTo(AppLifecycleState.paused);
      await app.thenASavedGameExistsFor('hexa-fit');

      await app.whenTheAppLifecycleChangesTo(AppLifecycleState.resumed);
      app
        ..thenTheStatShows('hudMoves', '1')
        ..thenUndoIsEnabled();
    },
  );
}
