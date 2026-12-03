import 'package:test/test.dart';

import '../support/board_mother.dart';

// The rows lie on the middle row of a radius-2 board (r = 0, q = -2 .. 2) and
// slide towards direction 0, whose edge is the cell q = 2.
const int towardsEdge = 0;

void main() {
  test('should_push_every_tile_against_the_edge_when_the_row_is_compacted', () {
    final board = BoardMother.hexWith(2, {
      BoardMother.at(-2, 0): 2,
      BoardMother.at(0, 0): 2,
      BoardMother.at(2, 0): 4,
    });

    final compacted = BoardMother.slideMergeRule().compact(board, towardsEdge);

    expect(compacted.occupied, {
      BoardMother.at(0, 0): BoardMother.tile(2),
      BoardMother.at(1, 0): BoardMother.tile(2),
      BoardMother.at(2, 0): BoardMother.tile(4),
    });
  });

  test('should_end_blank_4_4_when_the_row_2_2_4_merges_its_collisions', () {
    final rule = BoardMother.slideMergeRule();
    final board = rule.compact(
      BoardMother.hexWith(2, {
        BoardMother.at(-2, 0): 2,
        BoardMother.at(0, 0): 2,
        BoardMother.at(2, 0): 4,
      }),
      towardsEdge,
    );

    final result = rule.mergeCollisions(board, towardsEdge);

    expect(result.board.occupied, {
      BoardMother.at(1, 0): BoardMother.tile(4),
      BoardMother.at(2, 0): BoardMother.tile(4),
    });
    expect(result.merged, {BoardMother.at(1, 0): BoardMother.tile(4)});
  });

  test('should_end_blank_2_4_when_the_row_2_2_2_merges_its_collisions', () {
    final board = BoardMother.hexWith(2, {
      BoardMother.at(0, 0): 2,
      BoardMother.at(1, 0): 2,
      BoardMother.at(2, 0): 2,
    });

    final result = BoardMother.slideMergeRule().mergeCollisions(
      board,
      towardsEdge,
    );

    expect(result.board.occupied, {
      BoardMother.at(1, 0): BoardMother.tile(2),
      BoardMother.at(2, 0): BoardMother.tile(4),
    });
    expect(result.merged, {BoardMother.at(2, 0): BoardMother.tile(4)});
  });

  test(
    'should_track_the_product_where_it_lands_when_it_slides_after_merging',
    () {
      final board = BoardMother.hexWith(2, {
        BoardMother.at(0, 0): 2,
        BoardMother.at(1, 0): 2,
      });

      final result = BoardMother.slideMergeRule().mergeCollisions(
        board,
        towardsEdge,
      );

      expect(result.merged, {BoardMother.at(2, 0): BoardMother.tile(4)});
      expect(result.board.occupied, result.merged);
    },
  );

  test(
    'should_not_change_the_board_when_the_swipe_moves_and_merges_nothing',
    () {
      final board = BoardMother.hexWith(2, {
        BoardMother.at(1, 0): 2,
        BoardMother.at(2, 0): 4,
      });

      final changes = BoardMother.slideMergeRule().changes(board, towardsEdge);

      expect(changes, isFalse);
    },
  );

  test('should_leave_the_same_contents_when_a_swipe_that_changes_nothing_is_applied', () {
    final rule = BoardMother.slideMergeRule();
    final board = BoardMother.hexWith(2, {
      BoardMother.at(1, 0): 2,
      BoardMother.at(2, 0): 4,
    });

    final result = rule.mergeCollisions(
      rule.compact(board, towardsEdge),
      towardsEdge,
    );

    expect(result.board.occupied, board.occupied);
    expect(result.merged, isEmpty);
  });

  test(
    'should_change_the_board_when_two_equal_tiles_touch_against_the_edge',
    () {
      final board = BoardMother.hexWith(2, {
        BoardMother.at(1, 0): 2,
        BoardMother.at(2, 0): 2,
      });

      final changes = BoardMother.slideMergeRule().changes(board, towardsEdge);

      expect(changes, isTrue);
    },
  );

  test('should_change_the_board_when_a_tile_has_room_towards_the_edge', () {
    final board = BoardMother.hexWith(2, {BoardMother.at(0, 0): 2});

    final changes = BoardMother.slideMergeRule().changes(board, towardsEdge);

    expect(changes, isTrue);
  });

  test(
    'should_not_slide_when_the_board_is_full_and_no_neighbors_are_equal',
    () {
      final board = BoardMother.jammed();

      final canSlide = BoardMother.slideMergeRule().canSlide(board);

      expect(canSlide, isFalse);
    },
  );

  test('should_slide_when_one_cell_of_the_board_is_empty', () {
    final board = BoardMother.jammed().withoutCells([BoardMother.at(0, 0)]);

    final canSlide = BoardMother.slideMergeRule().canSlide(board);

    expect(canSlide, isTrue);
  });
}
