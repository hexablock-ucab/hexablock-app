import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/sort_mother.dart';

void main() {
  group('SortLevelBuilder', () {
    test(
      'should_refuse_with_s1_when_the_smallest_stack_is_above_the_largest',
      () {
        const smallest = 5;

        void attempt() =>
            SortMother.level(minStackSize: smallest, maxStackSize: 4);

        expect(attempt, throwsCheck('S1'));
      },
    );

    test('should_refuse_with_s1_when_a_stack_could_hold_a_block_to_remove', () {
      const largest = 10;

      void attempt() => SortMother.level(maxStackSize: largest);

      expect(attempt, throwsCheck('S1'));
    });

    test('should_refuse_with_s2_when_the_thresholds_are_not_descending', () {
      const first = 11;

      void attempt() =>
          SortMother.level(firstThreshold: first, secondThreshold: 16);

      expect(attempt, throwsCheck('S2'));
    });

    test('should_refuse_with_s2_when_the_second_threshold_is_below_one', () {
      const second = 0;

      void attempt() =>
          SortMother.level(firstThreshold: 5, secondThreshold: second);

      expect(attempt, throwsCheck('S2'));
    });

    test('should_refuse_the_tray_when_a_color_repeats', () {
      const colors = 'rr';

      void attempt() => SortMother.levelOfColors(colors);

      expect(attempt, throwsCheck('sort-colors'));
    });

    test('should_refuse_the_level_when_the_board_radius_is_below_one', () {
      const radius = 0;

      void attempt() => SortMother.level(radius: radius);

      expect(attempt, throwsCheck('sort-radius'));
    });

    test('should_refuse_the_level_when_the_goal_is_below_one', () {
      const goal = 0;

      void attempt() => SortMother.level(goal: goal);

      expect(attempt, throwsCheck('sort-goal'));
    });

    test('should_refuse_the_level_when_the_seed_is_negative', () {
      const seed = -1;

      void attempt() => SortMother.level(seed: seed);

      expect(attempt, throwsCheck('sort-seed'));
    });

    test('should_refuse_the_level_when_a_part_is_missing', () {
      const build = SortMother.levelWithoutParts;

      void attempt() => build();

      expect(attempt, throwsCheck('level-incomplete'));
    });
  });

  group('SortLevel', () {
    test('should_tell_its_goal_when_the_hud_shows_the_blocks_left', () {
      final level = SortMother.level(goal: 3);

      final goal = level.goal;

      expect(goal, 3);
    });

    test('should_tell_the_most_moves_of_each_star_count_when_the_hud_shows_the_next_one', () {
      final level = SortMother.level(firstThreshold: 24, secondThreshold: 18);

      final limits = [
        for (final stars in [3, 2, 1]) level.movesFor(stars),
      ];

      expect(limits, [18, 24, null]);
    });

    test(
      'should_give_an_empty_regular_board_of_its_radius_when_a_game_starts',
      () {
        final level = SortMother.level(radius: 2);

        final board = level.emptyBoard();

        expect(board.coordinates, hasLength(19));
        expect(board.emptyCoordinates, hasLength(19));
      },
    );

    test('should_draw_stacks_within_the_level_sizes_and_colors_when_the_tray_is_used', () {
      final level = SortMother.level(minStackSize: 2, maxStackSize: 3);
      var tray = SortMother.trayOf(level);
      final stacks = <ColorStack>[];

      for (var i = 0; i < 30; i++) {
        final draw = tray.next();
        stacks.add(draw.piece);
        tray = draw.rest;
      }

      expect(
        stacks.map((s) => s.tiles.length),
        everyElement(inInclusiveRange(2, 3)),
      );
      expect(
        stacks.expand((s) => s.tiles).toSet(),
        everyElement(isIn([TileColor.red, TileColor.cyan, TileColor.green])),
      );
    });

    test('should_give_every_player_the_same_tray_when_the_source_is_seeded_differently', () {
      final level = SortMother.level();
      final first = SortMother.trayOf(level, seed: 7).next().piece;

      final second = SortMother.trayOf(level, seed: 99).next().piece;

      expect(second.tiles, first.tiles);
    });

    test('should_not_win_when_the_removed_blocks_are_below_the_goal', () {
      final level = SortMother.level(goal: 2);

      final met = level.isGoalMet(1);

      expect(met, isFalse);
    });

    test('should_win_when_the_removed_blocks_reach_the_goal', () {
      final level = SortMother.level(goal: 2);

      final met = level.isGoalMet(2);

      expect(met, isTrue);
    });

    test('should_give_three_stars_when_the_level_is_won_within_the_second_threshold', () {
      final level = SortMother.level(firstThreshold: 30, secondThreshold: 24);

      final stars = level.starsFor(24);

      expect(stars, 3);
    });

    test('should_give_two_stars_when_the_level_is_won_within_only_the_first_threshold', () {
      final level = SortMother.level(firstThreshold: 30, secondThreshold: 24);

      final stars = level.starsFor(25);

      expect(stars, 2);
    });

    test(
      'should_give_one_star_when_the_level_is_won_beyond_both_thresholds',
      () {
        final level = SortMother.level(firstThreshold: 30, secondThreshold: 24);

        final stars = level.starsFor(31);

        expect(stars, 1);
      },
    );

    test('should_be_the_same_level_when_the_id_is_the_same', () {
      final first = SortMother.level(goal: 1);
      final other = SortMother.level(goal: 3);

      final same = first == other;

      expect(same, isTrue);
    });

    test('should_be_another_level_when_the_number_differs', () {
      final first = SortMother.level(number: 1);
      final second = SortMother.level(number: 2);

      final same = first == second;

      expect(same, isFalse);
    });
  });
}
