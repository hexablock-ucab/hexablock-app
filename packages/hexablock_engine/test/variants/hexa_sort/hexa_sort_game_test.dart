import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_random_source.dart';
import '../../support/level_mother.dart';
import '../../support/sort_mother.dart';

SortState _stateOn(Board<ColorStack> board) => SortState.start(
  board,
  LevelMother.sortLevel().trayFrom(FakeRandomSource()),
);

void main() {
  group('HexaSortRules', () {
    test('should_refuse_the_move_when_the_cell_already_holds_a_stack', () {
      final rules = SortMother.rules();
      final state = _stateOn(SortMother.board({(0, 0): 'r'}));

      final validation = rules.validate(state, (at: LevelMother.at(0, 0)));

      expect(validation.accepted, isFalse);
      expect(validation.reason, 'hexa-sort-cell-taken');
    });

    test(
      'should_count_the_move_and_offer_the_next_stack_when_a_stack_is_placed',
      () {
        final game = SortMother.game();
        final offered = game.state.offered;

        final accepted = game.submit((at: LevelMother.at(0, 0)));

        expect(accepted, isTrue);
        expect(game.state.moves, 1);
        expect(
          game.state.board.cellAt(LevelMother.at(0, 0)).tiles,
          offered.tiles,
        );
        expect(game.phase, PhaseKind.playing);
      },
    );

    test('should_score_ten_points_per_tile_and_win_when_the_removed_block_meets_the_goal', () {
      final rules = SortMother.rules(goal: 1);
      final state = _stateOn(
        SortMother.board({(0, 0): 'rrrrr', (1, 0): 'crrrrr'}),
      );

      final cascade = const CascadeTransferRule().resolveFrom(
        state.board,
        LevelMother.at(0, 0),
      );
      final after = state.withCascade(cascade.board, cascade.removed);
      final scored = after.withPointsAdded(
        const SortScoringPolicy().pointsFor(after),
      );

      expect(scored.goals, 1);
      expect(scored.score, 100);
      expect(rules.evaluate(scored), GameEnd.won);
      expect(rules.outcomeOf(scored).stat('score'), 100);
    });

    test('should_win_when_the_goal_is_met_even_if_the_board_is_full', () {
      final rules = SortMother.rules(goal: 1);
      final full = SortMother.board({
        (0, 0): 'v',
        (1, -1): 'y',
        (1, 0): 'o',
        (0, 1): 'y',
        (-1, 1): 'o',
        (-1, 0): 'y',
        (0, -1): 'o',
      }, radius: 1);

      final state = _stateOn(full)
          .withCascade(full, [TopBlock(TileColor.red, 10)]);

      expect(state.hasEmptyCell, isFalse);
      expect(rules.evaluate(state), GameEnd.won);
    });

    test('should_lose_when_the_board_is_full_and_the_goal_is_not_met', () {
      final rules = SortMother.rules(goal: 1);
      final state = _stateOn(
        SortMother.board({
          (0, 0): 'v',
          (1, -1): 'y',
          (1, 0): 'o',
          (0, 1): 'y',
          (-1, 1): 'o',
          (-1, 0): 'y',
        }, radius: 1),
      );

      final placed = rules.apply(state, (at: LevelMother.at(0, -1)));
      final resolved = rules.resolve(placed).state;

      expect(resolved.hasEmptyCell, isFalse);
      expect(rules.evaluate(resolved), GameEnd.lost);
    });

    test('should_play_the_same_game_when_the_same_moves_are_replayed', () {
      final first = SortMother.game();
      final second = SortMother.game();
      final moves = [
        for (final (q, r) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (1, -1)])
          (at: LevelMother.at(q, r)),
      ];

      for (final move in moves) {
        first.submit(move);
        second.submit(move);
      }

      expect(
        SortMother.contents(first.state.board),
        SortMother.contents(second.state.board),
      );
      expect(first.state.score, second.state.score);
      expect(first.state.offered.tiles, second.state.offered.tiles);
    });
  });

  group('SortLevelProgress', () {
    final progress = SortLevelProgress(
      LevelMother.sortLevel(firstThreshold: 30, secondThreshold: 24),
    );
    final at = DateTime.utc(2026, 12, 3);

    test('should_earn_a_result_only_when_the_level_is_won', () {
      final won = GameOutcome(GameEnd.won, {'score': 100, 'moves': 25});
      final lost = GameOutcome(GameEnd.lost, {'score': 100, 'moves': 25});

      expect(progress.earnsResult(won), isTrue);
      expect(progress.earnsResult(lost), isFalse);
    });

    test('should_give_the_stars_of_the_level_when_the_result_is_built', () {
      final outcome = GameOutcome(GameEnd.won, {'score': 130, 'moves': 25});

      final result = progress.resultOf(outcome, at);

      expect(result.stats, {'stars': 2, 'moves': 25, 'score': 130});
    });

    test('should_rank_more_stars_then_fewer_moves_then_the_earlier_date_when_two_results_are_compared', () {
      GameResult result(int stars, int moves, int day) => (
        stats: {'stars': stars, 'moves': moves, 'score': 0},
        achievedAt: DateTime.utc(2026, 12, day),
      );

      expect(progress.isBetter(result(3, 30, 5), result(2, 10, 1)), isTrue);
      expect(progress.isBetter(result(2, 10, 5), result(2, 12, 1)), isTrue);
      expect(progress.isBetter(result(2, 10, 1), result(2, 10, 5)), isTrue);
      expect(progress.isBetter(result(2, 10, 5), result(2, 10, 1)), isFalse);
    });

    test('should_refuse_a_result_when_its_date_is_not_utc', () {
      final outcome = GameOutcome(GameEnd.won, {'moves': 25});

      void attempt() => progress.resultOf(outcome, DateTime(2026, 12, 3));

      expect(attempt, throwsA(isA<InvalidValueError>()));
    });
  });

  group('SortState.restore', () {
    test(
      'should_restore_counters_and_source_cursor_when_rebuilding_sort_state',
      () {
        final level = LevelMother.sortLevel(seed: 42);
        final source = level.trayFrom(FakeRandomSource(0));
        final started = SortState.start(level.emptyBoard(), source);
        final afterMove = started.withStackPlaced(LevelMother.at(0, 0));

        final restored = SortState.restore(
          afterMove.board,
          afterMove.offered,
          source.restoredAt(afterMove.sourceCursor),
          1,
          afterMove.moves,
          100,
        );

        expect(restored.sourceCursor, afterMove.sourceCursor);
        expect(restored.goals, 1);
        expect(restored.moves, 1);
        expect(restored.score, 100);
        expect(
          restored.withStackPlaced(LevelMother.at(1, 0)).offered.tiles,
          afterMove.withStackPlaced(LevelMother.at(1, 0)).offered.tiles,
        );
      },
    );

    test('should_refuse_negative_counters_when_restoring_sort_state', () {
      final level = LevelMother.sortLevel();
      final source = level.trayFrom(FakeRandomSource(0));
      final started = SortState.start(level.emptyBoard(), source);

      expect(
        () =>
            SortState.restore(started.board, started.offered, source, -1, 0, 0),
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'sort-goals',
          ),
        ),
      );
      expect(
        () =>
            SortState.restore(started.board, started.offered, source, 0, -1, 0),
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'sort-moves',
          ),
        ),
      );
      expect(
        () =>
            SortState.restore(started.board, started.offered, source, 0, 0, -1),
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'sort-score',
          ),
        ),
      );
    });
  });
}
