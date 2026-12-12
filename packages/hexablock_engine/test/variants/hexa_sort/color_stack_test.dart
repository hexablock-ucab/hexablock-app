import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/sort_mother.dart';

void main() {
  test('should_take_the_run_of_the_top_color_when_the_top_block_is_read', () {
    final stack = SortMother.stack('crr');

    final block = stack.topBlock;

    expect(block.color, TileColor.red);
    expect(block.size, 2);
    expect(stack.isSingleBlock, isFalse);
  });

  test(
    'should_join_the_block_on_top_when_a_block_of_the_same_color_moves_in',
    () {
      final stack = SortMother.stack('cr');

      final grown = stack.withBlockOnTop(SortMother.block('r', 3));

      expect(SortMother.lettersOf(grown), 'crrrr');
      expect(grown.topBlock.size, 4);
    },
  );

  test('should_show_the_tile_below_when_the_top_block_leaves', () {
    final stack = SortMother.stack('crr');

    final rest = stack.withoutTopBlock();

    expect(SortMother.lettersOf(rest), 'c');
    expect(rest.isSingleBlock, isTrue);
  });

  test(
    'should_refuse_to_leave_an_empty_stack_when_the_only_block_is_taken',
    () {
      final stack = SortMother.stack('rr');

      void attempt() => stack.withoutTopBlock();

      expect(attempt, throwsStateError);
    },
  );

  test('should_reach_removal_when_two_blocks_join_into_ten_tiles', () {
    final six = SortMother.block('r', 6);
    final four = SortMother.block('r', 4);

    final joined = six.joinedWith(four);

    expect(joined.size, 10);
    expect(joined.reachesRemoval, isTrue);
  });

  test('should_not_reach_removal_when_the_block_has_nine_tiles', () {
    final block = SortMother.block('r', 9);

    final reaches = block.reachesRemoval;

    expect(reaches, isFalse);
  });

  test('should_refuse_the_join_when_the_colors_differ', () {
    final red = SortMother.block('r', 2);
    final cyan = SortMother.block('c', 2);

    void attempt() => red.joinedWith(cyan);

    expect(attempt, throwsCheck('block-color'));
  });

  test('should_refuse_the_stack_when_it_has_no_tile', () {
    const noTiles = '';

    void attempt() => SortMother.stack(noTiles);

    expect(attempt, throwsCheck('stack-empty'));
  });

  test('should_refuse_the_block_when_it_has_no_tile', () {
    const noTiles = 0;

    void attempt() => SortMother.block('r', noTiles);

    expect(attempt, throwsCheck('block-size'));
  });
}
