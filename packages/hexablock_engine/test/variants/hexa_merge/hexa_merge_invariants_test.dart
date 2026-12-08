import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/fake_random_source.dart';
import '../../support/merge_mother.dart';

void main() {
  group('Hexa Merge invariants and components (S7, S8)', () {
    test(
      'should_refuse_a_number_tile_when_its_value_is_not_a_power_of_two',
      () {
        const six = 6;

        NumberTile creating() => MergeMother.tile(six);

        expect(creating, throwsCheck('tile-value'));
      },
    );

    test('should_refuse_a_number_tile_when_its_value_is_below_two', () {
      const one = 1;

      NumberTile creating() => MergeMother.tile(one);

      expect(creating, throwsCheck('tile-value'));
    });

    test('should_double_the_value_when_merging_two_equal_number_tiles', () {
      final first = MergeMother.tile(1024);
      final second = MergeMother.tile(1024);

      final merged = first.mergedWith(second);

      expect(first.canMergeWith(second), isTrue);
      expect(first.canMergeWith(MergeMother.tile(512)), isFalse);
      expect(merged, MergeMother.tile(2048));
      expect(merged.value, 2048);
      expect(merged.toString(), 'NumberTile(2048)');
    });

    test('should_reach_the_target_when_the_tile_value_is_above_the_target', () {
      final target = MergeMother.tile(2048);
      final tile = MergeMother.tile(4096);

      final reached = tile.reaches(target);

      expect(reached, isTrue);
    });

    test(
      'should_not_reach_the_target_when_the_tile_value_is_below_the_target',
      () {
        final target = MergeMother.tile(2048);
        final tile = MergeMother.tile(1024);

        final reached = tile.reaches(target);

        expect(reached, isFalse);
      },
    );

    test(
      'should_throw_state_error_when_merging_number_tiles_of_different_values',
      () {
        final two = MergeMother.tile(2);
        final four = MergeMother.tile(4);

        NumberTile merging() => two.mergedWith(four);

        expect(merging, throwsStateError);
      },
    );

    test(
      'should_refuse_a_tile_spawn_when_its_tile_value_is_neither_two_nor_four',
      () {
        const eight = 8;

        TileSpawn creating() => MergeMother.spawn(value: eight);

        expect(creating, throwsCheck('spawn-tile'));
      },
    );

    test('should_refuse_a_tile_spawn_when_its_slot_draw_is_negative', () {
      const negativeDraw = -1;

      TileSpawn creating() => MergeMother.spawn(slotDraw: negativeDraw);

      expect(creating, throwsCheck('spawn-slot-draw'));
    });

    test(
      'should_refuse_a_tile_spawn_when_its_slot_draw_exceeds_thirty_two_bits',
      () {
        const overflowDraw = 0x100000000;

        TileSpawn creating() => MergeMother.spawn(slotDraw: overflowDraw);

        expect(creating, throwsCheck('spawn-slot-draw'));
      },
    );

    test('should_select_empty_cell_modulo_length_when_choosing_spawn_cell', () {
      final empty = [
        BoardMother.at(0, -1),
        BoardMother.at(1, -1),
        BoardMother.at(-1, 0),
      ];
      final spawn = MergeMother.spawn(value: 4, slotDraw: 5);

      final chosen = spawn.selectCell(empty);

      expect(spawn.tile, MergeMother.tile(4));
      expect(chosen, BoardMother.at(-1, 0));
    });

    test('should_throw_state_error_when_selecting_a_spawn_cell_from_no_empty_cells', () {
      final spawn = MergeMother.spawn();

      Coordinate selecting() => spawn.selectCell(const []);

      expect(selecting, throwsStateError);
    });

    test('should_refuse_a_tile_spawn_recipe_when_four_odds_are_below_zero', () {
      const negativeOdds = -1;

      TileSpawnRecipe creating() => MergeMother.recipe(negativeOdds);

      expect(creating, throwsCheck('spawn-odds'));
    });

    test(
      'should_refuse_a_tile_spawn_recipe_when_four_odds_are_above_hundred',
      () {
        const oddsAboveHundred = 101;

        TileSpawnRecipe creating() => MergeMother.recipe(oddsAboveHundred);

        expect(creating, throwsCheck('spawn-odds'));
      },
    );

    test('should_draw_a_two_when_four_odds_are_zero', () {
      final neverFour = MergeMother.recipe(0);
      final random = FakeRandomSource(123);

      final draw = neverFour.draw(random);

      expect(draw.value.tile, MergeMother.tile(2));
    });

    test('should_draw_a_four_and_advance_the_generator_as_far_as_a_two_when_four_odds_are_hundred', () {
      final alwaysFour = MergeMother.recipe(100);
      final random = FakeRandomSource(123);
      final twoDraw = MergeMother.recipe(0).draw(random);

      final fourDraw = alwaysFour.draw(random);

      expect(fourDraw.value.tile, MergeMother.tile(4));
      expect(fourDraw.next.state, twoDraw.next.state);
    });

    test('should_refuse_a_merge_state_when_the_score_is_negative', () {
      const negativeScore = -1;

      MergeState creating() => MergeMother.rawState(score: negativeScore);

      expect(creating, throwsCheck('merge-score'));
    });
  });
}
