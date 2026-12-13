import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/fit_mother.dart';

void main() {
  group('FitLevelBuilder', () {
    test('should_refuse_with_l2_when_a_cell_is_not_valid_in_the_topology', () {
      void attempt() => FitMother.level(
        figure: [
          [0, 0, 0],
        ],
      );

      expect(attempt, throwsCheck('L2'));
    });

    test('should_refuse_with_f1_when_the_figure_is_disconnected', () {
      void attempt() => FitMother.level(
        figure: [
          [0, 0],
          [1, 0],
          [3, 0],
          [4, 0],
        ],
      );

      expect(attempt, throwsCheck('F1'));
    });

    test('should_refuse_with_f1_when_the_figure_closes_a_hole', () {
      final ring = FitMother.ringAroundOrigin();

      void attempt() => FitMother.level(
        figure: ring,
        pieces: [ring.sublist(0, 3), ring.sublist(3)],
        parMoves: 2,
      );

      expect(attempt, throwsCheck('F1'));
    });

    test('should_refuse_with_f2_when_a_piece_is_disconnected', () {
      void attempt() => FitMother.level(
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

    test('should_refuse_with_f3_when_the_pieces_do_not_match_the_area', () {
      void attempt() => FitMother.level(
        pieces: [
          [
            [0, 0],
            [1, 0],
          ],
        ],
        parMoves: 1,
      );

      expect(attempt, throwsCheck('F3'));
    });

    test('should_refuse_with_f4_when_the_par_has_fewer_moves_than_pieces', () {
      void attempt() => FitMother.level(parMoves: 1);

      expect(attempt, throwsCheck('F4'));
    });

    test('should_refuse_the_topology_when_it_is_not_registered', () {
      void attempt() => FitMother.level(topology: 'square');

      expect(attempt, throwsCheck('board.topology'));
    });

    test('should_refuse_the_level_when_a_part_is_missing', () {
      void attempt() => FitMother.emptyBuilder().build();

      expect(attempt, throwsCheck('level-incomplete'));
    });
  });

  group('FitLevel', () {
    test('should_give_an_empty_board_in_the_shape_of_the_figure_when_a_game_starts', () {
      final level = FitMother.level();

      final board = level.emptyBoard();

      expect(
        board.coordinates.toSet(),
        FitMother.cells(FitMother.figure).toSet(),
      );
      expect(board.emptyCoordinates, hasLength(4));
    });

    test('should_hand_out_every_piece_in_order_when_the_source_is_drawn', () {
      final level = FitMother.level();
      var source = level.pieceSource();

      final ids = <int>[];
      while (!source.isExhausted) {
        final draw = source.next();
        ids.add(draw.piece.id);
        source = draw.rest;
      }

      expect(ids, [0, 1]);
    });

    test('should_give_three_stars_when_both_pars_are_met', () {
      final level = FitMother.level(parMoves: 3, parSeconds: 30);

      final stars = level.starsFor(3, 30);

      expect(stars, 3);
    });

    test('should_give_two_stars_when_only_the_time_par_is_met', () {
      final level = FitMother.level(parMoves: 3, parSeconds: 30);

      final stars = level.starsFor(4, 30);

      expect(stars, 2);
    });

    test('should_give_two_stars_when_only_the_move_par_is_met', () {
      final level = FitMother.level(parMoves: 3, parSeconds: 30);

      final stars = level.starsFor(3, 31);

      expect(stars, 2);
    });

    test('should_tell_both_pars_when_the_hud_shows_them', () {
      final level = FitMother.level(parMoves: 3, parSeconds: 30);

      final pars = [level.parMoves, level.parSeconds];

      expect(pars, [3, 30]);
    });

    test('should_give_one_star_when_no_par_is_met', () {
      final level = FitMother.level(parMoves: 3, parSeconds: 30);

      final stars = level.starsFor(9, 99);

      expect(stars, 1);
    });

    test('should_be_the_same_level_when_the_id_is_the_same', () {
      final first = FitMother.level(parMoves: 3);
      final other = FitMother.level(parMoves: 5);

      final same = first == other;

      expect(same, isTrue);
      expect(first.hashCode, other.hashCode);
    });

    test('should_be_another_level_when_the_id_differs', () {
      final first = FitMother.level(parMoves: 3);
      final next = FitMother.level(number: 2);

      final same = first == next;

      expect(same, isFalse);
    });
  });

  group('FitPiece', () {
    test(
      'should_cover_the_cells_of_its_turned_shape_when_rotated_and_placed',
      () {
        final piece = FitMother.firstPiece();

        final turned = piece.rotated(1);

        expect(turned.id, piece.id);
        expect(turned.size, 2);
        expect(turned.cells, {FitMother.at(0, 0), FitMother.at(0, 1)});
        expect(turned.cellsAt(FitMother.at(2, 0)), {
          FitMother.at(2, 0),
          FitMother.at(2, 1),
        });
      },
    );

    test('should_be_two_pieces_when_two_equal_shapes_have_different_ids', () {
      final first = FitMother.piece(id: 0);
      final second = FitMother.piece(id: 1);

      final same = first == second;

      expect(first.cells, second.cells);
      expect(same, isFalse);
    });

    test('should_refuse_the_piece_when_its_id_is_negative', () {
      void attempt() => FitMother.piece(
        id: -1,
        cells: [
          [0, 0],
        ],
      );

      expect(attempt, throwsCheck('piece-id'));
    });
  });
}
