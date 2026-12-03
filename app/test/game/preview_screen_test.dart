import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_place_the_offered_stack_when_the_player_taps_the_middle_of_the_sort_board',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-sort');

      await app.whenThePlayerTapsTheMiddleOfTheBoard();

      app.thenTheStatShows('statMovesShort', '1');
    },
  );

  testWidgets('should_show_no_move_when_the_player_opens_hexa_fit', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();

    await app.whenThePlayerOpensTheGame('hexa-fit');

    app
      ..thenTheGameScreenIsShown()
      ..thenTheStatShows('statMoves', '0');
  });
}
