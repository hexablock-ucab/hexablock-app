import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/game_mother.dart';

void main() {
  group('high-score progress (S11)', () {
    test(
      'should_keep_the_score_and_the_utc_date_when_an_outcome_becomes_a_result',
      () {
        final outcome = GameMother.outcome(stats: {'score': 120, 'moves': 9});
        final at = DateTime.utc(2026, 12, 2, 10, 30);

        final result = GameMother.highScore().resultOf(outcome, at);

        expect(result.stats, {'score': 120});
        expect(result.achievedAt, at);
        expect(result.achievedAt.isUtc, isTrue);
      },
    );

    test('should_earn_a_result_when_the_endless_game_is_lost', () {
      final outcome = GameMother.outcome(end: GameEnd.lost);

      final earns = GameMother.highScore().earnsResult(outcome);

      expect(earns, isTrue);
    });

    test('should_rank_the_candidate_better_when_its_score_is_higher', () {
      final higher = GameMother.result(200);
      final lower = GameMother.result(150);

      final better = GameMother.highScore().isBetter(higher, lower);

      expect(better, isTrue);
    });

    test('should_not_rank_the_candidate_better_when_its_score_is_lower', () {
      final lower = GameMother.result(150, at: DateTime.utc(2026));
      final higher = GameMother.result(200);

      final better = GameMother.highScore().isBetter(lower, higher);

      expect(better, isFalse);
    });

    test('should_rank_the_candidate_better_when_the_scores_tie_and_it_was_reached_earlier', () {
      final earlier = GameMother.result(100, at: DateTime.utc(2026, 12, 1));
      final later = GameMother.result(100, at: DateTime.utc(2026, 12, 2));

      final better = GameMother.highScore().isBetter(earlier, later);

      expect(better, isTrue);
    });

    test('should_keep_the_best_when_the_scores_tie_and_the_candidate_was_reached_later', () {
      final later = GameMother.result(100, at: DateTime.utc(2026, 12, 2));
      final earlier = GameMother.result(100, at: DateTime.utc(2026, 12, 1));

      final better = GameMother.highScore().isBetter(later, earlier);

      expect(better, isFalse);
    });

    test(
      'should_answer_zero_when_the_outcome_does_not_measure_the_statistic',
      () {
        final outcome = GameMother.outcome(stats: {'moves': 4});

        final result = GameMother.highScore().resultOf(
          outcome,
          DateTime.utc(2026),
        );

        expect(outcome.stat('score'), 0);
        expect(result.stats, {'score': 0});
      },
    );
  });
}
