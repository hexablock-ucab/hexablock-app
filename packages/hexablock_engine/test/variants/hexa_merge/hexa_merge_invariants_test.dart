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
        const invalidValues = [0, 1, 3, 6, -2];

        List<Object> errors() => [
          for (final value in invalidValues)
            () {
              try {
                MergeMother.tile(value);
              } on InvalidValueError catch (error) {
                return error.check;
              }
              return 'accepted';
            }(),
        ];

        expect(errors(), everyElement('tile-value'));
      },
    );

    test('should_merge_equal_number_tiles_into_double_value_and_check_target_when_merging', () {
      final first = MergeMother.tile(1024);
      final second = MergeMother.tile(1024);
      final different = MergeMother.tile(512);

      final merged = first.mergedWith(second);

      expect(first.canMergeWith(second), isTrue);
      expect(first.canMergeWith(different), isFalse);
      expect(merged, MergeMother.tile(2048));
      expect(merged.value, 2048);
      expect(merged.toString(), 'NumberTile(2048)');
      expect(first.reaches(MergeMother.tile(2048)), isFalse);
      expect(merged.reaches(MergeMother.tile(2048)), isTrue);
      expect(MergeMother.tile(4096).reaches(MergeMother.tile(2048)), isTrue);
    });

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

    test('should_refuse_a_tile_spawn_when_its_slot_draw_is_outside_thirty_two_bit_range', () {
      const negativeDraw = -1;
      const overflowDraw = 0x100000000;

      TileSpawn negative() => MergeMother.spawn(slotDraw: negativeDraw);
      TileSpawn overflow() => MergeMother.spawn(slotDraw: overflowDraw);

      expect(negative, throwsCheck('spawn-slot-draw'));
      expect(overflow, throwsCheck('spawn-slot-draw'));
    });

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

    test('should_refuse_a_tile_spawn_recipe_when_four_odds_are_outside_zero_to_hundred', () {
      TileSpawnRecipe negative() => MergeMother.recipe(-1);
      TileSpawnRecipe aboveHundred() => MergeMother.recipe(101);

      expect(negative, throwsCheck('spawn-odds'));
      expect(aboveHundred, throwsCheck('spawn-odds'));
    });

    test('should_draw_only_twos_when_four_odds_are_zero_and_only_fours_when_hundred', () {
      final neverFour = MergeMother.recipe(0);
      final alwaysFour = MergeMother.recipe(100);
      final random = FakeRandomSource(123);

      final twoDraw = neverFour.draw(random);
      final fourDraw = alwaysFour.draw(random);

      expect(twoDraw.value.tile, MergeMother.tile(2));
      expect(fourDraw.value.tile, MergeMother.tile(4));
      expect(twoDraw.next.state, fourDraw.next.state);
    });

    test('should_refuse_a_merge_state_when_the_score_is_negative', () {
      const negativeScore = -1;

      MergeState creating() => MergeMother.rawState(score: negativeScore);

      expect(creating, throwsCheck('merge-score'));
    });
  });
}
