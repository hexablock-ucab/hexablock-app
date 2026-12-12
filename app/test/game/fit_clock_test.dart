import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets('should_keep_the_clock_at_zero_when_the_player_reads_the_level', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);

    await app.whenSecondsPass(1.2);

    app.thenTheClockShows('0:00');
  });

  testWidgets('should_count_the_time_when_the_player_turns_a_piece', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);
    await app.whenThePlayerRotatesPieceRight(0);

    await app.whenSecondsPass(1.2);

    app.thenTheClockShows('0:01');
  });

  testWidgets('should_keep_the_clock_at_zero_when_the_level_restarts', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);
    await app.whenThePlayerRotatesPieceRight(0);
    await app.whenThePlayerPausesAndRestarts();

    await app.whenSecondsPass(1.2);

    app.thenTheClockShows('0:00');
  });

  testWidgets('should_go_on_counting_when_a_saved_game_had_its_first_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);
    await app.whenThePlayerRotatesPieceRight(0);
    await app.whenThePlayerPausesAndQuits();
    await app.whenThePlayerContinuesTheSavedLevel();

    await app.whenSecondsPass(1.2);

    app.thenTheClockShows('0:01');
  });

  testWidgets('should_keep_the_clock_at_zero_when_a_saved_game_had_no_move', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);
    await app.whenThePlayerPausesAndQuits();
    await app.whenThePlayerContinuesTheSavedLevel();

    await app.whenSecondsPass(1.2);

    app.thenTheClockShows('0:00');
  });

  testWidgets('should_count_each_second_once_when_the_game_was_paused', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.givenTheLevelIsOpen('hexa-fit', 1);
    await app.whenThePlayerRotatesPieceRight(0);
    await app.whenSecondsPass(1.2);
    await app.whenThePlayerPauses();
    await app.whenSecondsPass(1.2);

    await app.whenThePlayerContinues();

    app.thenTheClockShows('0:01');
  });
}
