import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// What a lost game shows before its sheet (spec 7.6).
void main() {
  Duration ms(int value) => Duration(milliseconds: value);

  Future<AppTestApi> aFullSortBoard(WidgetTester tester) async {
    final app = await AppTestApi(tester)
        .givenAFreshInstallation()
        .givenAnUnwinnableSortLevel()
        .givenTheLevelIsOpen('hexa-sort', 1);
    await app.whenThePlayerFillsTheBoard(settlesAtTheEnd: false);
    return app;
  }

  testWidgets('should_say_why_over_the_board_when_the_sort_board_fills_up', (
    tester,
  ) async {
    final app = await aFullSortBoard(tester);

    await app.whenTimePasses(ms(1400));

    app
      ..thenTheDefeatIsExplained(
        title: 'Tablero lleno',
        reason: 'No quedan casillas libres.',
      )
      ..thenNoSheetIsUpYet();
  });

  testWidgets('should_bring_the_sheet_at_once_when_the_board_is_tapped', (
    tester,
  ) async {
    final app = await aFullSortBoard(tester);
    await app.whenTimePasses(ms(1100));

    await app.whenThePlayerTapsTheLostBoard();
    await app.whenTimePasses(ms(400));

    app.thenTheDefeatPanelIsShown();
  });

  testWidgets('should_ignore_the_tap_when_it_comes_with_the_last_move', (
    tester,
  ) async {
    final app = await aFullSortBoard(tester);
    await app.whenTimePasses(ms(100));

    await app.whenThePlayerTapsTheLostBoard();
    await app.whenTimePasses(ms(400));

    app.thenNoSheetIsUpYet();
    await app.whenTheGameSettles();
  });
}
