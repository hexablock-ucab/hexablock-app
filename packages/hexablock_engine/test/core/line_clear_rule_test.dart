import 'package:test/test.dart';

import '../support/board_mother.dart';

void main() {
  test('should_clear_two_lines_and_13_cells_when_an_edge_row_and_a_long_row_cross_at_one_cell', () {
    final edgeRow = {for (var q = 0; q <= 4; q++) BoardMother.at(q, -4): 2};
    final longRow = {for (var r = -4; r <= 4; r++) BoardMother.at(0, r): 4};
    final board = BoardMother.hexWith(4, {
      ...edgeRow,
      ...longRow,
      BoardMother.at(-1, 0): 8,
    });

    final result = BoardMother.lineClearRule().clearFullRows(board);

    expect(result.lines, hasLength(2));
    expect(result.cleared, hasLength(13));
    expect(result.cleared, {...edgeRow.keys, ...longRow.keys});
    expect(result.board.occupied, {BoardMother.at(-1, 0): BoardMother.tile(8)});
  });

  test('should_clear_nothing_when_no_row_is_full', () {
    final board = BoardMother.hexWith(1, {
      BoardMother.at(-1, 0): 2,
      BoardMother.at(0, 0): 2,
    });

    final result = BoardMother.lineClearRule().clearFullRows(board);

    expect(result.lines, isEmpty);
    expect(result.cleared, isEmpty);
    expect(result.board.occupied, board.occupied);
  });

  test('should_name_the_rows_of_a_placement_when_it_would_fill_them', () {
    // Every cell of the board of radius 1 but the two that are placed.
    final board = BoardMother.hexWith(1, {
      for (final (q, r) in [(0, -1), (1, -1), (-1, 1), (0, 1), (-1, 0)])
        BoardMother.at(q, r): 2,
    });

    final rows = BoardMother.lineClearRule().rowsFilledBy(board, {
      BoardMother.at(0, 0),
    });

    expect(rows, hasLength(2));
    expect(rows.map((row) => row.length), everyElement(3));
  });
}
