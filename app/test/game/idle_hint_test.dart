import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets('should_show_the_hint_when_the_player_makes_no_first_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');

    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    app.thenTheHintIsShown();
  });

  testWidgets('should_show_no_hint_when_less_than_six_seconds_pass', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');

    await app.whenThePlayerWaits(const Duration(milliseconds: 5000));

    app.thenTheHintIsGone();
  });

  for (final game in ['hexa-fit', 'hexa-sort', 'hexa-merge']) {
    testWidgets('should_show_the_hint_of_${game}_when_it_waits', (
      tester,
    ) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      if (game == 'hexa-merge') {
        await app.givenTheGameIsOpen(game);
      } else {
        await app.givenTheLevelIsOpen(game, 1);
      }

      await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

      app.thenTheHintIsShown();
    });
  }

  testWidgets('should_take_the_hint_away_when_the_player_touches_the_screen', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    await app.whenThePlayerTouchesTheBoard();

    app.thenTheHintIsGone();
  });

  for (final (seconds, result) in [(19, 'no_hint'), (21, 'the_hint')]) {
    testWidgets(
      'should_show_${result}_when_${seconds}_seconds_pass_since_the_touch',
      (tester) async {
        final app = AppTestApi(tester).givenAFreshInstallation();
        await app.givenTheGameIsOpen('hexa-lines');
        await app.whenThePlayerWaits(const Duration(milliseconds: 6500));
        await app.whenThePlayerTouchesTheBoard();

        await app.whenThePlayerWaits(Duration(seconds: seconds));

        seconds < 20 ? app.thenTheHintIsGone() : app.thenTheHintIsShown();
      },
    );
  }

  testWidgets('should_never_show_the_hint_when_the_first_move_was_made', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
      0,
      const Duration(seconds: 2),
    );

    await app.whenThePlayerWaits(const Duration(seconds: 27));

    app.thenTheHintIsGone();
  });

  testWidgets('should_show_the_hint_again_when_the_game_restarts', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerDropsTrayPieceOnTheMiddleAnd(
      0,
      const Duration(seconds: 2),
    );
    await app.whenThePlayerPausesAndRestarts();

    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    app.thenTheHintIsShown();
  });

  testWidgets('should_show_no_hint_when_the_pause_is_open', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerPauses();

    await app.whenThePlayerWaits(const Duration(seconds: 7));

    app.thenTheHintIsGone();
  });

  testWidgets('should_show_the_hint_in_silence_when_it_plays', (tester) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    app.givenThePhoneIsStill();

    await app.whenThePlayerWaits(const Duration(seconds: 9));

    app.thenThePlayerHears([]);
  });
}
