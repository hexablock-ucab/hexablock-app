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

  testWidgets('should_show_the_first_piece_when_fit_waits_for_a_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);

    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    app.thenTheHintIsShown();
  });

  testWidgets('should_show_the_first_stack_when_sort_waits_for_a_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-sort', 1);

    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    app.thenTheHintIsShown();
  });

  testWidgets('should_show_the_swipe_when_merge_waits_for_a_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-merge');

    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    app.thenTheHintIsShown();
  });

  testWidgets('should_take_the_hint_away_when_the_player_touches_the_screen', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));

    await app.whenThePlayerTouchesTheBoard();

    app.thenTheHintIsGone();
  });

  testWidgets(
    'should_keep_the_hint_away_when_less_than_20_seconds_pass_since_a_touch',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenTheGameIsOpen('hexa-lines');
      await app.whenThePlayerWaits(const Duration(milliseconds: 6500));
      await app.whenThePlayerTouchesTheBoard();

      await app.whenThePlayerWaits(const Duration(seconds: 19));

      app.thenTheHintIsGone();
    },
  );

  testWidgets('should_show_the_hint_again_when_20_seconds_pass_since_a_touch', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));
    await app.whenThePlayerTouchesTheBoard();

    await app.whenThePlayerWaits(const Duration(seconds: 21));

    app.thenTheHintIsShown();
  });

  testWidgets('should_keep_the_hint_away_when_the_player_touches_twice', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheGameIsOpen('hexa-lines');
    await app.whenThePlayerWaits(const Duration(milliseconds: 6500));
    await app.whenThePlayerTouchesTheBoard();
    await app.whenThePlayerTouchesTheBoard();

    await app.whenThePlayerWaits(const Duration(seconds: 7));

    app.thenTheHintIsGone();
  });

  testWidgets(
    'should_keep_the_hint_away_when_the_player_touches_after_its_last_cycle',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenTheGameIsOpen('hexa-lines');
      await app.whenThePlayerWaits(const Duration(milliseconds: 17000));
      await app.whenThePlayerTouchesTheBoard();

      await app.whenThePlayerWaits(const Duration(seconds: 7));

      app.thenTheHintIsGone();
    },
  );

  testWidgets(
    'should_keep_the_hint_away_when_the_pause_closes_after_a_showing',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.givenTheGameIsOpen('hexa-lines');
      await app.whenThePlayerWaits(const Duration(milliseconds: 6500));
      await app.whenThePlayerPauses();
      await app.whenThePlayerContinues();

      await app.whenThePlayerWaits(const Duration(seconds: 7));

      app.thenTheHintIsGone();
    },
  );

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
