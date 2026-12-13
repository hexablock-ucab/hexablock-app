import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/merge_mother.dart';
import '../../support/merge_test_api.dart';

void main() {
  group('Hexa Merge rules, scoring, target and undo (S8–S11)', () {
    test('should_spawn_two_initial_tiles_with_nothing_to_undo_when_a_new_game_starts', () {
      const radius = 2;

      final game = MergeTestApi.newGame(radius: radius);

      expect(game.thenBoardSize, 19);
      expect(game.thenOccupied, hasLength(2));
      expect(
        game.thenOccupied.values.map((tile) => tile.value),
        everyElement(anyOf(2, 4)),
      );
      expect(game.thenScore, 0);
      expect(game.thenTargetReached, isFalse);
      expect(game.thenCapabilities.canUndo, isFalse);
      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenCapabilities.isTimed, isFalse);
      expect(game.thenProgressModel, isA<HighScoreProgress>());
    });

    test('should_compact_and_merge_tiles_across_all_six_hex_directions_when_swiping', () {
      final games =
          MergeDirectionsTestApi.givenTwoEqualTilesLinedUpTowardEachEdge();

      final accepted = games.whenSwipingEachGameTowardItsEdge();

      expect(accepted, everyElement(isTrue));
      expect(games.thenValuesAtTheEdges, everyElement(4));
    });

    test('should_merge_nearest_edge_once_when_three_equal_tiles_align', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2, (0, 0): 2},
        spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(0);

      expect(accepted, isTrue);
      expect(game.thenValueAt(1, 0), 2);
      expect(game.thenValueAt(2, 0), 4);
      expect(game.thenScore, 4);
    });

    test('should_merge_the_pair_nearest_the_edge_once_when_three_equal_tiles_slide_in_direction_two', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(0, 2): 2, (0, 1): 2, (0, 0): 2},
        spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(2);

      expect(accepted, isTrue);
      expect(game.thenValueAt(0, -2), 4);
      expect(game.thenValueAt(0, -1), 2);
      expect(game.thenScore, 4);
    });

    test('should_merge_the_pair_nearest_the_edge_once_when_three_equal_tiles_slide_in_direction_four', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(2, -2): 8, (1, -1): 8, (0, 0): 8},
        spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(4);

      expect(accepted, isTrue);
      expect(game.thenValueAt(-2, 2), 16);
      expect(game.thenValueAt(-1, 1), 8);
      expect(game.thenScore, 16);
    });

    test('should_not_chain_merge_in_one_swipe_when_two_two_four_align', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2, (0, 0): 4},
        spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(0);

      expect(accepted, isTrue);
      expect(game.thenValueAt(1, 0), 4);
      expect(game.thenValueAt(2, 0), 4);
      expect(game.thenScore, 4);
    });

    test('should_score_double_pair_merge_and_chain_on_next_swipe_when_four_equal_tiles_align', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2, (0, 0): 2, (1, 0): 2},
        spawns: [
          MergeMother.spawn(value: 2, slotDraw: 0),
          MergeMother.spawn(value: 4, slotDraw: 0),
        ],
      );

      game.whenSwipingSequence([0, 0]);

      expect(game.thenValueAt(2, 0), 8);
      expect(game.thenValueAt(1, 0), isNull);
      expect(game.thenScore, 16);
      expect(game.thenLastEventKinds, [
        'tiles-slid',
        'tiles-merged',
        'tile-spawned',
      ]);
    });

    test('should_say_where_every_tile_slid_when_a_swipe_merges_a_pair', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2, (0, 0): 2},
        spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
      );

      game.whenSwiping(0);

      final slid = game.thenLastEvents.first;
      final cells = slid.cells;
      expect(slid.kind, 'tiles-slid');
      expect(slid.amount, 3);
      expect(
        {for (var i = 0; i < cells.length; i += 2) (cells[i], cells[i + 1])},
        {
          (BoardMother.at(0, 0), BoardMother.at(2, 0)),
          (BoardMother.at(-1, 0), BoardMother.at(2, 0)),
          (BoardMother.at(-2, 0), BoardMother.at(1, 0)),
        },
      );
    });

    test('should_emit_only_tile_spawned_and_add_zero_points_when_swipe_moves_without_merging', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2},
        spawns: [MergeMother.spawn(value: 4, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(0);

      expect(accepted, isTrue);
      expect(game.thenValueAt(2, 0), 2);
      expect(game.thenValueAt(0, -2), 4);
      expect(game.thenScore, 0);
      expect(game.thenLastEventKinds, ['tiles-slid', 'tile-spawned']);
      expect(game.thenLastEvents.last.cells, [BoardMother.at(0, -2)]);
    });

    test('should_refuse_stationary_swipe_and_preserve_undo_snapshot_when_nothing_moves', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(1, 0): 2},
        spawns: [MergeMother.spawn(value: 4, slotDraw: 2)],
      ).givenSwipesPlayed([0]);
      final occupiedBefore = Map.of(game.thenOccupied);

      final accepted = game.whenSwiping(0);

      expect(accepted, isFalse);
      expect(game.thenRejection, 'hexa-merge-nothing-moves');
      expect(game.thenOccupied, occupiedBefore);
      expect(game.thenCapabilities.canUndo, isTrue);
    });

    test('should_refuse_the_swipe_when_the_direction_is_below_zero', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(0, 0): 2},
        spawns: [MergeMother.spawn(value: 4, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(-1);

      expect(accepted, isFalse);
      expect(game.thenRejection, 'hexa-merge-nothing-moves');
      expect(game.thenOccupied, {BoardMother.at(0, 0): MergeMother.tile(2)});
    });

    test('should_refuse_the_swipe_when_the_direction_is_past_the_last_board_direction', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(0, 0): 2},
        spawns: [MergeMother.spawn(value: 4, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(6);

      expect(accepted, isFalse);
      expect(game.thenRejection, 'hexa-merge-nothing-moves');
      expect(game.thenOccupied, {BoardMother.at(0, 0): MergeMother.tile(2)});
    });

    test('should_continue_playing_and_emit_target_reached_when_forming_2048_for_the_first_time', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 1024, (-1, 0): 1024},
        spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(0);

      expect(accepted, isTrue);
      expect(game.thenValueAt(2, 0), 2048);
      expect(game.thenTargetReached, isTrue);
      expect(game.thenPhase, PhaseKind.playing);
      expect(game.thenScore, 2048);
      expect(game.thenLastEventKinds, [
        'tiles-slid',
        'tiles-merged',
        'target-reached',
        'tile-spawned',
      ]);
    });

    test(
      'should_not_emit_target_reached_again_when_forming_2048_a_second_time',
      () {
        final game = MergeTestApi.onBoard(
          radius: 2,
          occupied: {(-2, 0): 1024, (-1, 0): 1024, (-1, 1): 1024},
          spawns: [
            MergeMother.spawn(value: 2, slotDraw: 0),
            MergeMother.spawn(value: 2, slotDraw: 0),
          ],
          targetReached: true,
        );

        final accepted = game.whenSwiping(0);

        expect(accepted, isTrue);
        expect(game.thenTargetReached, isTrue);
        expect(game.thenPhase, PhaseKind.playing);
        expect(game.thenLastEventKinds, [
          'tiles-slid',
          'tiles-merged',
          'tile-spawned',
        ]);
      },
    );

    test('should_continue_playing_when_full_board_still_has_an_adjacent_mergeable_pair', () {
      final game = MergeTestApi.onBoard(
        radius: 1,
        occupied: {
          (0, -1): 2,
          (1, -1): 4,
          (-1, 0): 8,
          (0, 0): 16,
          (1, 0): 2,
          (-1, 1): 64,
          (0, 1): 2,
        },
        spawns: [MergeMother.spawn(value: 4, slotDraw: 0)],
      );

      final accepted = game.whenSwiping(1);

      expect(accepted, isTrue);
      expect(game.thenPhase, PhaseKind.playing);
      expect(game.thenValueAt(1, 0), 4);
      expect(game.thenScore, 4);
    });

    test(
      'should_end_lost_and_report_score_when_full_board_has_no_valid_swipe',
      () {
        final game = MergeTestApi.onBoard(
          radius: 1,
          score: 320,
          occupied: {
            (1, -1): 4,
            (-1, 0): 8,
            (0, 0): 16,
            (1, 0): 32,
            (-1, 1): 64,
            (0, 1): 128,
          },
          spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
        );

        final accepted = game.whenSwiping(2);

        expect(accepted, isTrue);
        expect(game.thenOccupied, hasLength(7));
        expect(game.thenPhase, PhaseKind.lost);
        expect(game.thenOutcome.end, GameEnd.lost);
        expect(game.thenOutcome.stats, {'score': 320});
      },
    );

    test(
      'should_refuse_undo_and_keep_the_lost_board_when_the_game_is_lost',
      () {
        final game = MergeTestApi.onBoard(
          radius: 1,
          score: 320,
          occupied: {
            (1, -1): 4,
            (-1, 0): 8,
            (0, 0): 16,
            (1, 0): 32,
            (-1, 1): 64,
            (0, 1): 128,
          },
          spawns: [MergeMother.spawn(value: 2, slotDraw: 0)],
        ).givenSwipesPlayed([2]);
        final lostBoard = Map.of(game.thenOccupied);

        final undone = game.whenUndoing();

        expect(undone, isFalse);
        expect(game.thenPhase, PhaseKind.lost);
        expect(game.thenOccupied, lostBoard);
        expect(game.thenScore, 320);
      },
    );

    test('should_restore_board_score_and_cursor_and_exhaust_history_when_undoing_after_merge', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2},
        seed: 42,
      );
      final boardBefore = Map.of(game.thenOccupied);
      final cursorBefore = game.thenSourceCursor;
      game.givenSwipesPlayed([0]);

      final undone = game.whenUndoing();

      expect(undone, isTrue);
      expect(game.thenOccupied, boardBefore);
      expect(game.thenScore, 0);
      expect(game.thenSourceCursor, cursorBefore);
      expect(game.thenCapabilities.canUndo, isFalse);
    });

    test('should_refuse_a_second_undo_and_keep_the_board_when_undoing_twice_in_a_row', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2},
        seed: 42,
      ).givenSwipesPlayed([0]).givenUndoneOnce();
      final boardAfterUndo = Map.of(game.thenOccupied);

      final undoneAgain = game.whenUndoing();

      expect(undoneAgain, isFalse);
      expect(game.thenOccupied, boardAfterUndo);
      expect(game.thenScore, 0);
    });

    test('should_spawn_the_same_tile_in_the_same_cell_when_repeating_an_undone_swipe', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 2, (-1, 0): 2},
        seed: 42,
      ).givenSwipesPlayed([0]);
      final boardAfterFirst = Map.of(game.thenOccupied);
      final scoreAfterFirst = game.thenScore;
      game.givenUndoneOnce();

      final replayed = game.whenSwiping(0);

      expect(replayed, isTrue);
      expect(game.thenOccupied, boardAfterFirst);
      expect(game.thenScore, scoreAfterFirst);
    });

    test('should_clear_target_reached_and_emit_target_reached_again_when_undoing_first_2048_merge', () {
      final game = MergeTestApi.onBoard(
        radius: 2,
        occupied: {(-2, 0): 1024, (-1, 0): 1024},
        spawns: [
          MergeMother.spawn(value: 2, slotDraw: 0),
          MergeMother.spawn(value: 4, slotDraw: 1),
        ],
      ).givenSwipesPlayed([0]).givenUndoneOnce();

      final replayed = game.whenSwiping(0);

      expect(replayed, isTrue);
      expect(game.thenTargetReached, isTrue);
      expect(game.thenScore, 2048);
      expect(game.thenLastEventKinds, [
        'tiles-slid',
        'tiles-merged',
        'target-reached',
        'tile-spawned',
      ]);
    });

    test('should_produce_identical_boards_and_scores_when_replayed_with_the_same_seed', () {
      const swipes = [0, 1, 2, 3, 4, 5];
      final first = MergeTestApi.newGame(seed: 42).givenSwipesPlayed(swipes);
      final second = MergeTestApi.newGame(seed: 42);

      second.whenSwipingSequence(swipes);

      expect(second.thenOccupied, first.thenOccupied);
      expect(second.thenScore, first.thenScore);
    });

    test('should_spawn_the_same_next_tile_when_resumed_from_the_saved_source_cursor', () {
      final uninterrupted = MergeTestApi.newGame(seed: 99)
          .givenSwipesPlayed([0, 2, 4]);
      final resumed = MergeTestApi.newGame(seed: 99)
          .givenSwipesPlayed([0, 2])
          .givenResumedFromCursor(seed: 99);

      resumed.whenSwiping(4);

      expect(resumed.thenOccupied, uninterrupted.thenOccupied);
      expect(resumed.thenScore, uninterrupted.thenScore);
    });
  });
}
