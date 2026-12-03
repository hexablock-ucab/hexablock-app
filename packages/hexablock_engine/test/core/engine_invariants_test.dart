import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/game_mother.dart';

void main() {
  group('invariants of the engine checked at creation (S2)', () {
    test(
      'should_refuse_the_outcome_when_a_statistic_key_is_not_a_lowercase_name',
      () {
        const stats = {'Score': 3};

        GameOutcome creating() => GameMother.outcome(stats: stats);

        expect(creating, throwsCheck('stat-key'));
      },
    );

    test('should_refuse_the_outcome_when_a_statistic_is_negative', () {
      const stats = {'score': -1};

      GameOutcome creating() => GameMother.outcome(stats: stats);

      expect(creating, throwsCheck('stat-value'));
    });

    test(
      'should_refuse_negative_seconds_when_the_timer_adds_them_to_the_outcome',
      () {
        final outcome = GameMother.outcome();

        GameOutcome adding() => outcome.withSeconds(-1);

        expect(adding, throwsCheck('stat-value'));
      },
    );

    test('should_refuse_changes_to_the_statistics_when_they_are_read', () {
      final stats = GameMother.outcome().stats;

      void changing() => stats['score'] = 99;

      expect(changing, throwsUnsupportedError);
    });

    test('should_refuse_the_change_when_a_rejected_move_has_no_reason', () {
      const cause = ChangeCause.moveRejected;

      StateChange<int> creating() =>
          GameMother.stateChange(cause: cause, rejection: '');

      expect(creating, throwsCheck('state-change-rejection'));
    });

    test('should_refuse_the_change_when_an_applied_move_has_a_reason', () {
      const cause = ChangeCause.moveApplied;

      StateChange<int> creating() =>
          GameMother.stateChange(cause: cause, rejection: 'test.cell-taken');

      expect(creating, throwsCheck('state-change-rejection'));
    });

    test(
      'should_refuse_the_capabilities_when_the_game_redoes_without_undo',
      () {
        const redo = true;

        CapabilitySet creating() => GameMother.capabilities(redo: redo);

        expect(creating, throwsCheck('capability-redo'));
      },
    );

    test(
      'should_refuse_the_capabilities_when_an_untimed_game_hides_its_board',
      () {
        const hides = true;

        CapabilitySet creating() =>
            GameMother.capabilities(undo: true, hidesBoardWhilePaused: hides);

        expect(creating, throwsCheck('capability-hidden-board'));
      },
    );

    test('should_answer_no_capability_when_the_set_is_empty', () {
      final none = GameMother.noCapabilities();

      final answers = [
        none.canUndo,
        none.canRedo,
        none.isTimed,
        none.hidesBoardWhilePaused,
      ];

      expect(answers, [false, false, false, false]);
      expect(none.elapsedSeconds, 0);
    });

    test('should_refuse_the_history_when_its_limit_is_below_one', () {
      const limit = 0;

      Object creating() => GameMother.history(limit: limit);

      expect(creating, throwsCheck('history-limit'));
    });

    test('should_refuse_the_fixed_source_when_it_has_no_piece', () {
      const values = <int>[];

      Object creating() => GameMother.fixedSource(values);

      expect(creating, throwsCheck('pieces-empty'));
    });

    test('should_refuse_to_restore_a_fixed_source_when_the_cursor_is_past_the_last_piece', () {
      final source = GameMother.fixedSource([2, 4]);

      Object restoring() => source.restoredAt(3);

      expect(restoring, throwsCheck('piece-cursor'));
    });

    test(
      'should_refuse_to_restore_a_fixed_source_when_the_cursor_is_negative',
      () {
        final source = GameMother.fixedSource([2, 4]);

        Object restoring() => source.restoredAt(-1);

        expect(restoring, throwsCheck('piece-cursor'));
      },
    );

    test('should_refuse_the_result_when_its_date_is_not_utc', () {
      final local = DateTime(2026, 12, 2);

      GameResult creating() =>
          GameMother.highScore().resultOf(GameMother.outcome(), local);

      expect(creating, throwsCheck('result-utc'));
    });
  });
}
