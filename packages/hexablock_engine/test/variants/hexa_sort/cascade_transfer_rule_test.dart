import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/level_mother.dart';
import '../../support/sort_mother.dart';

Cascade _placeAt(Map<(int, int), String> stacks, (int, int) placed) =>
    const CascadeTransferRule().resolveFrom(
      SortMother.board(stacks),
      LevelMother.at(placed.$1, placed.$2),
    );

void main() {
  test('should_move_the_smaller_top_block_onto_the_larger_when_two_neighbors_share_a_color', () {
    final cascade = _placeAt({(0, 0): 'rr', (1, 0): 'rrr'}, (0, 0));

    expect(SortMother.contents(cascade.board), {(1, 0): 'rrrrr'});
    expect(cascade.events.map((e) => e.kind), ['stack-transferred']);
    expect(cascade.events.single.cells, [
      LevelMother.at(0, 0),
      LevelMother.at(1, 0),
    ]);
  });

  test('should_move_onto_the_placed_stack_when_the_two_blocks_tie', () {
    final cascade = _placeAt({(0, 0): 'crrr', (1, 0): 'rrr'}, (0, 0));

    expect(SortMother.contents(cascade.board), {(0, 0): 'crrrrrr'});
  });

  test('should_move_onto_the_lower_cell_when_a_tie_does_not_touch_the_changed_stack', () {
    final cascade = _placeAt({(0, 0): 'y', (1, 0): 'g', (2, 0): 'g'}, (0, 0));

    expect(SortMother.contents(cascade.board), {(0, 0): 'y', (1, 0): 'gg'});
  });

  test('should_run_first_the_pair_whose_other_cell_is_lowest_when_several_pairs_touch_the_changed_stack', () {
    final cascade = _placeAt(
      {(0, 0): 'r', (1, 0): 'rr', (-1, 0): 'rr'},
      (0, 0),
    );

    expect(SortMother.contents(cascade.board), {(1, 0): 'rr', (-1, 0): 'rrr'});
  });

  test('should_remove_the_block_and_count_it_when_it_reaches_ten_tiles', () {
    final cascade = _placeAt({(0, 0): 'rrrrr', (1, 0): 'crrrrr'}, (0, 0));

    expect(SortMother.contents(cascade.board), {(1, 0): 'c'});
    expect(cascade.removed.single.size, 10);
    expect(cascade.events.map((e) => e.kind), [
      'stack-transferred',
      'block-removed',
    ]);
  });

  test('should_go_on_with_the_tile_below_when_a_removed_block_uncovers_it', () {
    final cascade = _placeAt(
      {(0, 0): 'grrrrr', (1, 0): 'rrrrr', (-1, 0): 'gg'},
      (0, 0),
    );

    expect(SortMother.contents(cascade.board), {(-1, 0): 'ggg'});
    expect(cascade.removed.single.size, 10);
  });

  test('should_change_nothing_when_no_neighbor_shares_the_top_color', () {
    final cascade = _placeAt({(0, 0): 'rc', (1, 0): 'r'}, (0, 0));

    expect(SortMother.contents(cascade.board), {(0, 0): 'rc', (1, 0): 'r'});
    expect(cascade.events, isEmpty);
  });
}
