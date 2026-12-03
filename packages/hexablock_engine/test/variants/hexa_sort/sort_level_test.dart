import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/fake_random_source.dart';
import '../../support/level_mother.dart';

void main() {
  group('SortLevelBuilder', () {
    test(
      'should_refuse_with_s1_when_the_smallest_stack_is_above_the_largest',
      () {
        void attempt() =>
            LevelMother.sortLevel(minStackSize: 5, maxStackSize: 4);

        expect(attempt, throwsCheck('S1'));
      },
    );

    test('should_refuse_with_s1_when_a_stack_could_hold_a_block_to_remove', () {
      void attempt() => LevelMother.sortLevel(maxStackSize: 10);

      expect(attempt, throwsCheck('S1'));
    });

    test('should_refuse_with_s2_when_the_thresholds_are_not_descending', () {
      void attempt() =>
          LevelMother.sortLevel(firstThreshold: 11, secondThreshold: 16);

      expect(attempt, throwsCheck('S2'));
    });

    test('should_refuse_with_s2_when_the_second_threshold_is_below_one', () {
      void attempt() =>
          LevelMother.sortLevel(firstThreshold: 5, secondThreshold: 0);

      expect(attempt, throwsCheck('S2'));
    });

    test('should_refuse_the_tray_when_a_color_repeats', () {
      void attempt() =>
          LevelMother.sortLevel(colors: const [TileColor.red, TileColor.red]);

      expect(attempt, throwsCheck('sort-colors'));
    });

    test(
      'should_refuse_the_level_when_the_board_goal_or_seed_is_out_of_range',
      () {
        expect(
          () => LevelMother.sortLevel(radius: 0),
          throwsCheck('sort-radius'),
        );
        expect(() => LevelMother.sortLevel(goal: 0), throwsCheck('sort-goal'));
        expect(() => LevelMother.sortLevel(seed: -1), throwsCheck('sort-seed'));
      },
    );

    test('should_refuse_the_level_when_a_part_is_missing', () {
      void attempt() => SortLevelBuilder(LevelMother.topologies()).build();

      expect(attempt, throwsCheck('level-incomplete'));
    });
  });

  group('SortLevel', () {
    test(
      'should_give_an_empty_regular_board_of_its_radius_when_a_game_starts',
      () {
        final level = LevelMother.sortLevel(radius: 2);

        final board = level.emptyBoard();

        expect(board.coordinates, hasLength(19));
        expect(board.emptyCoordinates, hasLength(19));
      },
    );

    test('should_draw_stacks_within_the_level_sizes_and_colors_when_the_tray_is_used', () {
      final level = LevelMother.sortLevel(minStackSize: 2, maxStackSize: 3);
      var tray = level.trayFrom(FakeRandomSource());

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
      final level = LevelMother.sortLevel();

      final first = level.trayFrom(FakeRandomSource(7)).next().piece;
      final second = level.trayFrom(FakeRandomSource(99)).next().piece;

      expect(first.tiles, second.tiles);
    });

    test('should_win_when_the_removed_blocks_reach_the_goal', () {
      final level = LevelMother.sortLevel(goal: 2);

      expect(level.isGoalMet(1), isFalse);
      expect(level.isGoalMet(2), isTrue);
    });

    test('should_give_one_star_per_threshold_met_when_the_level_is_won', () {
      final level = LevelMother.sortLevel(
        firstThreshold: 30,
        secondThreshold: 24,
      );

      expect(level.starsFor(24), 3);
      expect(level.starsFor(25), 2);
      expect(level.starsFor(31), 1);
    });

    test('should_be_the_same_level_when_the_id_is_the_same', () {
      final first = LevelMother.sortLevel(goal: 1);
      final other = LevelMother.sortLevel(goal: 3);

      expect(first, other);
      expect(first, isNot(LevelMother.sortLevel(number: 2)));
    });
  });
}
