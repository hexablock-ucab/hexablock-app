import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_show_the_level_select_when_the_player_opens_a_level_game',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();

      await app.whenThePlayerOpensTheGame('hexa-fit');

      app.thenTheLevelSelectIsShown();
    },
  );

  testWidgets(
    'should_place_the_picked_stack_when_the_player_taps_the_middle_of_the_sort_board',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-sort');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerPicksTrayPiece(1);

      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      app.thenTheStatShows('statMovesShort', '1');
    },
  );

  testWidgets('should_show_no_move_when_the_player_opens_a_hexa_fit_level', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-fit');

    await app.whenThePlayerPicksTheLevel(1);

    app
      ..thenTheGameScreenIsShown()
      ..thenTheStatShows('statMoves', '0');
  });

  testWidgets('should_go_back_to_the_levels_when_the_player_pauses_and_quits', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheGame('hexa-sort');
    await app.whenThePlayerPicksTheLevel(1);

    await app.whenThePlayerPausesAndQuits();

    app.thenTheLevelSelectIsShown();
  });
}
