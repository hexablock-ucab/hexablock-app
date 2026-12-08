import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/sort_mother.dart';
import '../../support/sort_test_api.dart';

void main() {
  group('HexaSortRules', () {
    test('should_refuse_the_move_when_the_cell_already_holds_a_stack', () {
      final game = SortTestApi.onBoard({(0, 0): 'r'});

      final accepted = game.whenPlacing(0, 0);

      expect(accepted, isFalse);
      expect(game.thenRejection, 'hexa-sort-cell-taken');
    });

    test(
      'should_count_the_move_and_offer_the_next_stack_when_a_stack_is_placed',
      () {
        final game = SortTestApi.onBoard({}, offered: 'crr', next: ['g']);

        final accepted = game.whenPlacing(0, 0);

        expect(accepted, isTrue);
        expect(game.thenMoves, 1);
        expect(game.thenStackAt(0, 0), 'crr');
        expect(game.thenOffered, 'g');
        expect(game.thenPhase, PhaseKind.playing);
      },
    );

    test('should_score_ten_points_per_tile_and_win_when_the_removed_block_meets_the_goal', () {
      final game = SortTestApi.onBoard(
        {(1, 0): 'crrrrr'},
        offered: 'rrrrr',
        goal: 1,
      );

      game.whenPlacing(0, 0);

      expect(game.thenGoals, 1);
      expect(game.thenScore, 100);
      expect(game.thenPhase, PhaseKind.won);
      expect(game.thenOutcome.stat('score'), 100);
    });

    test('should_win_when_the_goal_is_met_even_if_the_board_is_full', () {
      final game = SortTestApi.onBoard(
        {
          (0, 0): 'v',
          (1, -1): 'yrrrrr',
          (1, 0): 'o',
          (0, 1): 'y',
          (-1, 1): 'o',
          (-1, 0): 'y',
        },
        offered: 'orrrrr',
        radius: 1,
        goal: 1,
      );

      game.whenPlacing(0, -1);

      expect(game.thenHasEmptyCell, isFalse);
      expect(game.thenGoals, 1);
      expect(game.thenPhase, PhaseKind.won);
    });

    test('should_lose_when_the_board_is_full_and_the_goal_is_not_met', () {
      final game = SortTestApi.onBoard(
        {
          (0, 0): 'v',
          (1, -1): 'y',
          (1, 0): 'o',
          (0, 1): 'y',
          (-1, 1): 'o',
          (-1, 0): 'y',
        },
        offered: 'o',
        radius: 1,
        goal: 1,
      );

      game.whenPlacing(0, -1);

      expect(game.thenHasEmptyCell, isFalse);
      expect(game.thenPhase, PhaseKind.lost);
    });

    test('should_play_the_same_game_when_the_same_moves_are_replayed', () {
      const moves = [(0, 0), (1, 0), (-1, 0), (0, 1), (1, -1)];
      final first = SortTestApi.newGame().givenStacksPlaced(moves);
      final second = SortTestApi.newGame();

      second.whenPlayingSequence(moves);

      expect(second.thenBoard, first.thenBoard);
      expect(second.thenScore, first.thenScore);
      expect(second.thenOffered, first.thenOffered);
    });
  });

  group('SortLevelProgress', () {
    SortTestApi game() =>
        SortTestApi.newGame(firstThreshold: 30, secondThreshold: 24);

    test('should_earn_a_result_when_the_level_is_won', () {
      final won = SortMother.outcome(GameEnd.won, score: 100, moves: 25);

      final earns = game().whenAskingWhetherItEarnsAResult(won);

      expect(earns, isTrue);
    });

    test('should_earn_no_result_when_the_level_is_lost', () {
      final lost = SortMother.outcome(GameEnd.lost, score: 100, moves: 25);

      final earns = game().whenAskingWhetherItEarnsAResult(lost);

      expect(earns, isFalse);
    });

    test('should_give_the_stars_of_the_level_when_the_result_is_built', () {
      final outcome = SortMother.outcome(GameEnd.won, score: 130, moves: 25);

      final result = game().whenBuildingTheResult(
        outcome,
        DateTime.utc(2026, 12, 3),
      );

      expect(result.stats, {'stars': 2, 'moves': 25, 'score': 130});
    });

    test('should_rank_first_more_stars_when_two_results_are_compared', () {
      final candidate = SortMother.result(stars: 3, moves: 30, day: 5);
      final best = SortMother.result(stars: 2, moves: 10, day: 1);

      final better = game().whenComparing(candidate, best);

      expect(better, isTrue);
    });

    test(
      'should_rank_first_fewer_moves_when_two_results_have_the_same_stars',
      () {
        final candidate = SortMother.result(stars: 2, moves: 10, day: 5);
        final best = SortMother.result(stars: 2, moves: 12, day: 1);

        final better = game().whenComparing(candidate, best);

        expect(better, isTrue);
      },
    );

    test(
      'should_rank_first_the_earlier_date_when_stars_and_moves_are_the_same',
      () {
        final candidate = SortMother.result(stars: 2, moves: 10, day: 1);
        final best = SortMother.result(stars: 2, moves: 10, day: 5);

        final better = game().whenComparing(candidate, best);

        expect(better, isTrue);
      },
    );

    test(
      'should_not_rank_first_the_later_date_when_stars_and_moves_are_the_same',
      () {
        final candidate = SortMother.result(stars: 2, moves: 10, day: 5);
        final best = SortMother.result(stars: 2, moves: 10, day: 1);

        final better = game().whenComparing(candidate, best);

        expect(better, isFalse);
      },
    );

    test('should_refuse_a_result_when_its_date_is_not_utc', () {
      final outcome = SortMother.outcome(GameEnd.won, moves: 25);

      void attempt() =>
          game().whenBuildingTheResult(outcome, DateTime(2026, 12, 3));

      expect(attempt, throwsA(isA<InvalidValueError>()));
    });
  });
}
