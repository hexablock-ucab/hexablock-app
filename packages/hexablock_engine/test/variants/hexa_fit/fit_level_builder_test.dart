import 'package:test/test.dart';

import '../../support/level_mother.dart';

void main() {
  test('should_build_the_level_when_every_check_of_the_format_passes', () {
    final level = LevelMother.fitLevel();

    expect(level.figure, hasLength(4));
    expect(level.pieces.map((p) => p.shape.size), [2, 2]);
    expect(level.topology.id, 'hex');
  });

  test(
    'should_give_two_pieces_their_own_identity_when_their_shapes_are_equal',
    () {
      final level = LevelMother.fitLevel();

      final ids = level.pieces.map((p) => p.id).toSet();

      expect(ids, {0, 1});
      expect(level.pieces[0] == level.pieces[1], isFalse);
    },
  );

  test('should_refuse_the_level_with_check_board_topology_when_the_topology_is_not_registered', () {
    void attempt() => LevelMother.fitLevel(topology: 'square');

    expect(attempt, throwsCheck('board.topology'));
  });

  test(
    'should_refuse_the_level_with_check_l2_when_a_cell_is_not_a_hex_coordinate',
    () {
      void attempt() => LevelMother.fitLevel(
        pieces: [
          [
            [0, 0],
            [1, 0],
          ],
          [
            [0, 0],
            [1, 0, 0],
          ],
        ],
      );

      expect(attempt, throwsCheck('L2'));
    },
  );

  test('should_refuse_the_level_with_check_f1_when_the_figure_has_two_separate_parts', () {
    void attempt() => LevelMother.fitLevel(
      figure: [
        [0, 0],
        [1, 0],
        [3, 0],
        [4, 0],
      ],
    );

    expect(attempt, throwsCheck('F1'));
  });

  test('should_refuse_the_level_with_check_f1_when_a_ring_of_six_cells_closes_an_empty_one', () {
    final ring = [
      [1, 0],
      [1, -1],
      [0, -1],
      [-1, 0],
      [-1, 1],
      [0, 1],
    ];

    void attempt() => LevelMother.fitLevel(
      figure: ring,
      pieces: [ring.sublist(0, 3), ring.sublist(3)],
    );

    expect(attempt, throwsCheck('F1'));
  });

  test('should_refuse_the_level_with_check_f2_when_a_piece_has_cells_that_are_not_neighbors', () {
    void attempt() => LevelMother.fitLevel(
      pieces: [
        [
          [0, 0],
          [2, 0],
        ],
        [
          [0, 0],
          [1, 0],
        ],
      ],
    );

    expect(attempt, throwsCheck('F2'));
  });

  test('should_refuse_the_level_with_check_f3_when_the_pieces_cover_more_cells_than_the_figure', () {
    void attempt() => LevelMother.fitLevel(
      pieces: [
        [
          [0, 0],
          [1, 0],
          [2, 0],
        ],
        [
          [0, 0],
          [1, 0],
        ],
      ],
    );

    expect(attempt, throwsCheck('F3'));
  });

  test('should_refuse_the_level_with_check_f4_when_the_move_par_is_below_the_number_of_pieces', () {
    void attempt() => LevelMother.fitLevel(parMoves: 1);

    expect(attempt, throwsCheck('F4'));
  });
}
