import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/level_board_layout.dart';

// The board the levels sit on (spec §6.7).
void main() {
  List<int> rowsOf(int levels) =>
      LevelBoardLayout(levels, width: 390, height: 500, squash: .9).rows;

  test('should_use_rows_of_three_when_the_count_is_a_multiple_of_three', () {
    final rows = rowsOf(15);

    expect(rows, [3, 3, 3, 3, 3]);
  });

  test('should_alternate_two_and_three_when_the_rows_close_exactly', () {
    final rows = rowsOf(10);

    expect(rows, [2, 3, 2, 3]);
  });

  test('should_leave_the_last_row_short_when_no_alternation_closes', () {
    final rows = rowsOf(11);

    expect(rows, [3, 3, 3, 2]);
  });

  test('should_keep_the_radius_between_40_and_56_when_the_stage_changes', () {
    const squash = .9;

    final small = LevelBoardLayout(15, width: 360, height: 200, squash: squash);
    final large = LevelBoardLayout(3, width: 900, height: 900, squash: squash);

    expect(small.radius, 40);
    expect(large.radius, 56);
  });

  test('should_fit_every_level_in_the_width_when_the_phone_is_small', () {
    final board = LevelBoardLayout(15, width: 360, height: 400, squash: .9);

    final halfCell = board.cellWidth / 2;

    expect(board.centres.length, 15);
    for (final centre in board.centres) {
      expect(centre.dx - halfCell, greaterThanOrEqualTo(0));
      expect(centre.dx + halfCell, lessThanOrEqualTo(360));
    }
  });

  test('should_grow_past_the_stage_when_the_levels_do_not_fit', () {
    final board = LevelBoardLayout(30, width: 360, height: 400, squash: .9);

    final size = board.size;

    expect(size.height, greaterThan(400));
  });
}
