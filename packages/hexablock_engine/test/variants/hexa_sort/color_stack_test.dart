import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';

const _red = TileColor.red;
const _cyan = TileColor.cyan;

void main() {
  test('should_take_the_run_of_the_top_color_when_the_top_block_is_read', () {
    final stack = ColorStack(const [_cyan, _red, _red]);

    final block = stack.topBlock;

    expect(block.color, _red);
    expect(block.size, 2);
    expect(stack.isSingleBlock, isFalse);
  });

  test(
    'should_join_the_block_on_top_when_a_block_of_the_same_color_moves_in',
    () {
      final stack = ColorStack(const [_cyan, _red]);

      final grown = stack.withBlockOnTop(TopBlock(_red, 3));

      expect(grown.tiles, [_cyan, _red, _red, _red, _red]);
      expect(grown.topBlock.size, 4);
    },
  );

  test('should_show_the_tile_below_when_the_top_block_leaves', () {
    final stack = ColorStack(const [_cyan, _red, _red]);

    final rest = stack.withoutTopBlock();

    expect(rest.tiles, [_cyan]);
    expect(rest.isSingleBlock, isTrue);
  });

  test(
    'should_refuse_to_leave_an_empty_stack_when_the_only_block_is_taken',
    () {
      final stack = ColorStack(const [_red, _red]);

      expect(stack.withoutTopBlock, throwsStateError);
    },
  );

  test('should_reach_removal_when_two_blocks_join_into_ten_tiles', () {
    final block = TopBlock(_red, 6).joinedWith(TopBlock(_red, 4));

    expect(block.size, 10);
    expect(block.reachesRemoval, isTrue);
    expect(TopBlock(_red, 9).reachesRemoval, isFalse);
  });

  test('should_refuse_the_join_when_the_colors_differ', () {
    void attempt() => TopBlock(_red, 2).joinedWith(TopBlock(_cyan, 2));

    expect(attempt, throwsCheck('block-color'));
  });

  test('should_refuse_an_empty_stack_or_block_when_created', () {
    expect(() => ColorStack(const []), throwsCheck('stack-empty'));
    expect(() => TopBlock(_red, 0), throwsCheck('block-size'));
  });
}
