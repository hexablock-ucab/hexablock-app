import 'package:test/test.dart';

import '../../support/sort_test_api.dart';

void main() {
  test('should_move_the_smaller_top_block_onto_the_larger_when_two_neighbors_share_a_color', () {
    final game = SortTestApi.onBoard({(1, 0): 'rrr'}, offered: 'rr');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(1, 0): 'rrrrr'});
    expect(game.thenLastEventKinds, ['stack-transferred']);
    expect(game.thenLastEventCells, [
      [(0, 0), (1, 0)],
    ]);
  });

  test('should_move_onto_the_placed_stack_when_the_two_blocks_tie', () {
    final game = SortTestApi.onBoard({(1, 0): 'rrr'}, offered: 'crrr');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(0, 0): 'crrrrrr'});
  });

  test('should_move_onto_the_lower_cell_when_a_tie_does_not_touch_the_changed_stack', () {
    final game = SortTestApi.onBoard({(1, 0): 'g', (2, 0): 'g'}, offered: 'y');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(0, 0): 'y', (1, 0): 'gg'});
  });

  test('should_take_the_smallest_neighbor_first_when_several_pairs_touch_the_changed_stack', () {
    final game = SortTestApi.onBoard({
      (0, -1): 'rrrrr',
      (1, 0): 'r',
      (0, 1): 'rr',
    }, offered: 'rrr');

    game.whenPlacing(0, 0);

    expect(game.thenLastEventCells, [
      [(1, 0), (0, 0)],
      [(0, 1), (0, 0)],
      [(0, -1), (0, 0)],
      [(0, 0)],
    ]);
    expect(game.thenLastEventAmounts, [1, 2, 5, 11]);
  });

  test('should_take_the_lowest_cell_first_when_the_smallest_neighbors_tie', () {
    final game = SortTestApi.onBoard({
      (1, 0): 'rr',
      (-1, 0): 'rr',
    }, offered: 'r');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(1, 0): 'rr', (-1, 0): 'rrr'});
  });

  test('should_remove_the_block_and_count_it_when_it_reaches_ten_tiles', () {
    final game = SortTestApi.onBoard({(1, 0): 'crrrrr'}, offered: 'rrrrr');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(1, 0): 'c'});
    expect(game.thenGoals, 1);
    expect(game.thenTilesRemovedLastMove, 10);
    expect(game.thenLastEventKinds, ['stack-transferred', 'block-removed']);
  });

  test('should_go_on_with_the_tile_below_when_a_removed_block_uncovers_it', () {
    final game = SortTestApi.onBoard({
      (1, 0): 'rrrrr',
      (-1, 0): 'gg',
    }, offered: 'grrrrr');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(-1, 0): 'ggg'});
    expect(game.thenGoals, 1);
    expect(game.thenTilesRemovedLastMove, 10);
  });

  test('should_change_nothing_when_no_neighbor_shares_the_top_color', () {
    final game = SortTestApi.onBoard({(1, 0): 'r'}, offered: 'rc');

    game.whenPlacing(0, 0);

    expect(game.thenBoard, {(0, 0): 'rc', (1, 0): 'r'});
    expect(game.thenLastEventKinds, isEmpty);
  });

  test('should_report_every_transfer_and_removal_with_its_tiles_when_a_stack_starts_a_long_cascade', () {
    final game = SortTestApi.onBoard(
      {
        (0, -1): 'ooccccccc',
        (1, -1): 'roooo',
        (1, 0): 'yrrrrrrrr',
        (-1, 0): 'ggg',
        (-1, 1): 'vvvvv',
        (0, 1): 'yyg',
        (2, -2): 'vv',
        (-2, 1): 'cccyy',
        (2, 0): 'ggo',
        (-1, -1): 'yyy',
        (1, 1): 'rrc',
      },
      offered: 'rrccc',
      goal: 3,
    );

    game.whenPlacing(0, 0);

    expect(game.thenLastEventKinds, [
      'stack-transferred',
      'block-removed',
      'stack-transferred',
      'stack-transferred',
      'block-removed',
    ]);
    expect(game.thenLastEventCells, [
      [(0, 0), (0, -1)],
      [(0, -1)],
      [(0, -1), (1, -1)],
      [(0, 0), (1, 0)],
      [(1, 0)],
    ]);
    expect(game.thenLastEventAmounts, [3, 10, 2, 2, 10]);
    expect(game.thenScore, 200);
    expect(game.thenGoals, 2);
  });
}
