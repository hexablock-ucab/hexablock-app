import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/game_engine_test_api.dart';

Duration _seconds(double s) => Duration(microseconds: (s * 1000000).round());

void main() {
  group('the timer (S8)', () {
    test('should_count_61_seconds_without_the_pause_when_the_level_is_won_after_a_pause', () {
      final game = GameEngineTestApi.newGame(target: 2, timed: true)
          .givenPlacedAt([
            [0, -1],
          ])
          .givenClockAdvanced(_seconds(40.6))
          .givenPaused()
          .givenClockAdvanced(_seconds(30))
          .givenResumed()
          .givenClockAdvanced(_seconds(20.7));

      game.whenPlacing(1, -1);

      expect(game.thenPhase, PhaseKind.won);
      expect(game.thenCapabilities.elapsedSeconds, 61);
      expect(
        game.thenOutcome
            .withSeconds(game.thenCapabilities.elapsedSeconds)
            .stat('seconds'),
        61,
      );
    });

    test('should_stop_counting_for_good_when_the_game_is_over', () {
      final game = GameEngineTestApi.newGame(target: 2, timed: true)
          .givenPlacedAt([
            [0, -1],
          ])
          .givenClockAdvanced(_seconds(12.5))
          .givenPlacedAt([
            [1, -1],
          ])
          .givenResumed();

      game.whenClockAdvances(_seconds(100));

      expect(game.thenCapabilities.elapsedSeconds, 12);
    });

    test('should_stop_counting_when_the_game_is_lost', () {
      final game = GameEngineTestApi.newGame(pieces: [2], timed: true)
          .givenPlacedAt([
            [0, 0],
          ]);

      game.whenClockAdvances(_seconds(30));

      expect(game.thenPhase, PhaseKind.lost);
      expect(game.thenCapabilities.elapsedSeconds, 0);
    });

    test('should_count_whole_seconds_truncated_when_the_game_is_running', () {
      final game = GameEngineTestApi.newGame(timed: true).givenPlacedAt([
        [0, 0],
      ]);

      game.whenClockAdvances(_seconds(12.9));

      expect(game.thenCapabilities.elapsedSeconds, 12);
    });

    test('should_count_nothing_when_no_move_was_made', () {
      final game = GameEngineTestApi.newGame(timed: true)
          .givenClockAdvanced(_seconds(10))
          .givenPaused()
          .givenResumed();

      game.whenClockAdvances(_seconds(5));

      expect(game.thenCapabilities.isTimed, isTrue);
      expect(game.thenCapabilities.elapsedSeconds, 0);
    });

    test('should_answer_zero_seconds_when_the_game_is_not_timed', () {
      final game = GameEngineTestApi.newGame().givenPlacedAt([
        [0, 0],
      ]);

      game.whenClockAdvances(_seconds(5));

      expect(game.thenCapabilities.isTimed, isFalse);
      expect(game.thenCapabilities.elapsedSeconds, 0);
    });

    test('should_hide_the_board_while_paused_when_the_timed_game_asks_it', () {
      final game = GameEngineTestApi.newGame(
        timed: true,
        hidesBoardWhilePaused: true,
      );

      game.whenPausing();

      expect(game.thenPhase, PhaseKind.paused);
      expect(game.thenCapabilities.hidesBoardWhilePaused, isTrue);
    });
  });
}
