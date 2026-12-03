import 'package:test/test.dart';

import '../support/board_mother.dart';

void main() {
  test('should_have_61_cells_and_9_rows_per_axis_when_a_hex_board_of_radius_4_is_built', () {
    final board = BoardMother.emptyHex(4);

    final rows = board.rows;

    expect(board.coordinates, hasLength(61));
    expect(rows, hasLength(27));
    for (var axis = 0; axis < 3; axis++) {
      expect(
        rows.skip(axis * 9).take(9).map((row) => row.length),
        unorderedEquals([5, 6, 7, 8, 9, 8, 7, 6, 5]),
      );
    }
  });

  test(
    'should_give_every_interior_cell_six_neighbors_when_the_board_has_radius_4',
    () {
      final board = BoardMother.emptyHex(4);
      final interior = BoardMother.emptyHex(3).coordinates;

      final counts = interior.map((at) => board.neighborsOf(at).length).toSet();

      expect(counts, {6});
      expect(board.neighborsOf(BoardMother.at(4, 0)), hasLength(3));
      expect(board.directionCount, 6);
    },
  );

  test(
    'should_list_the_coordinates_in_the_fixed_order_when_the_board_is_built',
    () {
      final board = BoardMother.emptyHex(1);

      final coordinates = board.coordinates;

      expect(
        coordinates,
        BoardMother.cells([
          [0, -1],
          [1, -1],
          [-1, 0],
          [0, 0],
          [1, 0],
          [-1, 1],
          [0, 1],
        ]),
      );
      expect(board.inFixedOrder(coordinates.reversed), coordinates);
    },
  );

  test('should_refuse_the_board_with_check_board_empty_when_the_radius_is_negative', () {
    void attempt() => BoardMother.emptyHex(-1);

    expect(attempt, throwsCheck('board-empty'));
  });

  test('should_refuse_the_board_with_check_board_cell_when_a_cell_is_not_valid_in_the_topology', () {
    void attempt() => BoardMother.figure([
      [0, 0],
      [1, 0, 0],
    ]);

    expect(attempt, throwsCheck('board-cell'));
  });

  test('should_refuse_the_board_with_check_board_content_when_a_content_lies_outside_the_board', () {
    void attempt() => BoardMother.hexWith(2, {BoardMother.at(3, 0): 2});

    expect(attempt, throwsCheck('board-content'));
  });

  test('should_refuse_the_new_board_with_check_board_content_when_a_cell_is_added_outside_it', () {
    final board = BoardMother.emptyHex(1);

    void attempt() => board.withCell(BoardMother.at(5, 5), BoardMother.tile(2));

    expect(attempt, throwsCheck('board-content'));
  });

  test('should_keep_the_old_board_when_a_cell_is_added_to_a_new_one', () {
    final board = BoardMother.emptyHex(1);

    final next = board.withCell(BoardMother.at(0, 0), BoardMother.tile(2));

    expect(board.isEmptyAt(BoardMother.at(0, 0)), isTrue);
    expect(next.cellAt(BoardMother.at(0, 0)), BoardMother.tile(2));
    expect(next.occupied, {BoardMother.at(0, 0): BoardMother.tile(2)});
    expect(next.emptyCoordinates, hasLength(6));
  });

  test('should_empty_the_given_cells_when_cells_are_removed', () {
    final board = BoardMother.hexWith(1, {
      BoardMother.at(0, 0): 2,
      BoardMother.at(1, 0): 4,
    });

    final next = board.withoutCells([
      BoardMother.at(0, 0),
      BoardMother.at(9, 9),
    ]);

    expect(next.occupied, {BoardMother.at(1, 0): BoardMother.tile(4)});
  });

  test('should_be_full_when_every_cell_holds_a_content', () {
    final board = BoardMother.emptyHex(1);
    final contents = {
      for (final at in board.coordinates) at: BoardMother.tile(2),
    };

    final full = board.withCells(contents);

    expect(full.isFull, isTrue);
    expect(board.isFull, isFalse);
    expect(full.emptyCoordinates, isEmpty);
  });

  test('should_refuse_the_query_when_the_cell_asked_for_is_empty', () {
    final board = BoardMother.emptyHex(1);

    void attempt() => board.cellAt(BoardMother.at(0, 0));

    expect(attempt, throwsStateError);
  });

  test(
    'should_answer_the_neighbor_towards_a_direction_when_it_lies_on_the_board',
    () {
      final board = BoardMother.emptyHex(1);

      final neighbor = board.neighborTowards(BoardMother.at(0, 0), 0);

      expect(neighbor, BoardMother.at(1, 0));
      expect(board.hasNeighborTowards(BoardMother.at(1, 0), 0), isFalse);
    },
  );

  test('should_refuse_the_query_when_the_neighbor_towards_a_direction_is_off_the_board', () {
    final board = BoardMother.emptyHex(1);

    void attempt() => board.neighborTowards(BoardMother.at(1, 0), 0);

    expect(attempt, throwsStateError);
  });

  test('should_place_only_when_every_cell_is_on_the_board_and_empty', () {
    final board = BoardMother.hexWith(1, {BoardMother.at(0, 0): 2});

    final free = board.canPlace({BoardMother.at(1, 0), BoardMother.at(0, 1)});

    expect(free, isTrue);
    expect(
      board.canPlace({BoardMother.at(1, 0), BoardMother.at(0, 0)}),
      isFalse,
    );
    expect(
      board.canPlace({BoardMother.at(1, 0), BoardMother.at(2, 0)}),
      isFalse,
    );
  });

  test('should_list_the_cells_nearest_the_edge_first_when_the_board_is_ordered_towards_a_direction', () {
    final board = BoardMother.emptyHex(1);

    final ordered = board.orderedTowards(3);

    expect(ordered.first, BoardMother.at(-1, 0));
    expect(ordered.last, BoardMother.at(1, 0));
    expect(ordered, hasLength(7));
  });

  test('should_build_a_board_of_any_cells_when_a_figure_is_given', () {
    final board = BoardMother.figure([
      [0, 0],
      [1, 0],
      [5, 5],
    ]);

    final coordinates = board.coordinates;

    expect(
      coordinates,
      BoardMother.cells([
        [0, 0],
        [1, 0],
        [5, 5],
      ]),
    );
    expect(board.contains(BoardMother.at(0, 1)), isFalse);
    expect(board.isEmptyAt(BoardMother.at(0, 1)), isFalse);
  });

  test('should_refuse_a_change_when_a_returned_collection_is_modified', () {
    final board = BoardMother.emptyHex(1);

    void attempt() => board.coordinates.clear();

    expect(attempt, throwsUnsupportedError);
  });
}
