import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_place_a_piece_and_enable_undo_when_the_player_drops_on_hexa_fit',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);

      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      app
        ..thenTheStatShows('statMoves', '1')
        ..thenUndoIsEnabled();
    },
  );

  testWidgets(
    'should_undo_a_placed_piece_when_the_player_taps_undo_in_hexa_fit',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenThePlayerTapsUndo();

      app
        ..thenRedoIsEnabled()
        ..thenTrayPieceIsShown(0);
    },
  );

  testWidgets('should_hide_the_board_when_the_player_pauses_hexa_fit', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-fit');
    await app.whenThePlayerPicksTheLevel(1);

    await app.whenThePlayerPauses();

    app
      ..thenThePauseMenuIsShown()
      ..thenTheBoardIsHidden();
  });

  testWidgets(
    'should_reset_moves_when_the_player_restarts_hexa_fit_from_pause',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenThePlayerPausesAndRestarts();

      app.thenTheStatShows('statMoves', '0');
    },
  );

  testWidgets(
    'should_reset_moves_when_the_player_restarts_hexa_sort_from_pause',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-sort');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenThePlayerPausesAndRestarts();

      app.thenTheStatShows('statMovesShort', '0');
    },
  );

  testWidgets(
    'should_score_points_when_the_player_drops_a_piece_on_hexa_lines',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');
      await app.whenThePlayerPicksTrayPiece(0);

      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      app
        ..thenTheStatIsNot('statScore', '0')
        ..thenTrayPieceIsGone(0);
    },
  );

  testWidgets(
    'should_offer_continue_when_the_player_quits_hexa_lines_from_pause',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheGameIsOpen('hexa-lines');
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenThePlayerPausesAndQuits();

      app.thenContinueCardIsShown();
    },
  );

  testWidgets(
    'should_restore_the_saved_game_when_the_player_continues_hexa_lines',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAHexaLinesGameWasQuit();

      await app.whenThePlayerContinuesTheLastGame();

      app
        ..thenTheGameScreenIsShown()
        ..thenTheStatIsNot('statScore', '0');
    },
  );

  testWidgets(
    'should_reset_score_when_the_player_restarts_hexa_lines_from_pause',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');
      await app.whenThePlayerPicksTrayPiece(0);
      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      await app.whenThePlayerPausesAndRestarts();

      app.thenTheStatShows('statScore', '0');
    },
  );

  testWidgets(
    'should_enable_single_undo_when_the_player_swipes_on_hexa_merge',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-merge');

      await app.whenThePlayerSwipesTheBoard();

      app
        ..thenUndoIsEnabled()
        ..thenRedoIsDisabled();
    },
  );

  testWidgets(
    'should_consume_the_single_undo_when_the_player_undoes_in_hexa_merge',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-merge');
      await app.whenThePlayerSwipesTheBoard();

      await app.whenThePlayerTapsUndo();

      app
        ..thenUndoIsDisabled()
        ..thenRedoIsDisabled();
    },
  );

  testWidgets(
    'should_offer_continue_when_the_player_quits_hexa_merge_from_pause',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenTheGameIsOpen('hexa-merge');
      await app.whenThePlayerSwipesTheBoard();

      await app.whenThePlayerPausesAndQuits();

      app.thenContinueCardIsShown();
    },
  );

  testWidgets(
    'should_continue_the_saved_game_when_the_player_resumes_hexa_merge',
    (tester) async {
      final app = await AppTestApi(tester)
          .givenAFreshInstallation()
          .givenAHexaMergeGameWasQuit();

      await app.whenThePlayerContinuesTheLastGame();

      app.thenTheGameScreenIsShown();
    },
  );
}
