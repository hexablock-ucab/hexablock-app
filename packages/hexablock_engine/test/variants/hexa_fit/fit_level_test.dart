import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/level_mother.dart';

void main() {
  group('FitLevelBuilder', () {
    test('should_refuse_with_l2_when_a_cell_is_not_valid_in_the_topology', () {
      void attempt() => LevelMother.fitLevel(
        figure: [
          [0, 0, 0],
        ],
      );

      expect(attempt, throwsCheck('L2'));
    });

    test('should_refuse_with_f1_when_the_figure_is_disconnected', () {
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

    test('should_refuse_with_f1_when_the_figure_closes_a_hole', () {
      final ring = [
        for (final c in HexTopology().neighborsOf(LevelMother.at(0, 0)))
          [c.component(0), c.component(1)],
      ];

      void attempt() => LevelMother.fitLevel(
        figure: ring,
        pieces: [ring.sublist(0, 3), ring.sublist(3)],
        parMoves: 2,
      );

      expect(attempt, throwsCheck('F1'));
    });

    test('should_refuse_with_f2_when_a_piece_is_disconnected', () {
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

    test('should_refuse_with_f3_when_the_pieces_do_not_match_the_area', () {
      void attempt() => LevelMother.fitLevel(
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
      void attempt() => LevelMother.fitLevel(parMoves: 1);

      expect(attempt, throwsCheck('F4'));
    });

    test('should_refuse_the_topology_when_it_is_not_registered', () {
      void attempt() => LevelMother.fitLevel(topology: 'square');

      expect(attempt, throwsCheck('board.topology'));
    });

    test('should_refuse_the_level_when_a_part_is_missing', () {
      void attempt() => FitLevelBuilder(LevelMother.topologies()).build();

      expect(attempt, throwsCheck('level-incomplete'));
    });
  });

  group('FitLevel', () {
    test('should_give_an_empty_board_in_the_shape_of_the_figure_when_a_game_starts', () {
      final level = LevelMother.fitLevel();

      final board = level.emptyBoard();

      expect(
        board.coordinates.toSet(),
        LevelMother.cells(LevelMother.fitFigure).toSet(),
      );
      expect(board.emptyCoordinates, hasLength(4));
    });

    test('should_hand_out_every_piece_in_order_when_the_source_is_drawn', () {
      final level = LevelMother.fitLevel();
      var source = level.pieceSource();

      final ids = <int>[];
      while (!source.isExhausted) {
        final draw = source.next();
        ids.add(draw.piece.id);
        source = draw.rest;
      }

      expect(ids, [0, 1]);
    });

    test('should_give_one_star_per_par_met_when_the_level_is_solved', () {
      final level = LevelMother.fitLevel(parMoves: 3, parSeconds: 30);

      expect(level.starsFor(3, 30), 3);
      expect(level.starsFor(4, 30), 2);
      expect(level.starsFor(3, 31), 2);
      expect(level.starsFor(9, 99), 1);
    });

    test('should_be_the_same_level_when_the_id_is_the_same', () {
      final first = LevelMother.fitLevel(parMoves: 3);
      final other = LevelMother.fitLevel(parMoves: 5);
      final next = LevelMother.fitLevel(number: 2);

      expect(first, other);
      expect(first.hashCode, other.hashCode);
      expect(first, isNot(next));
    });
  });

  group('FitPiece', () {
    test(
      'should_cover_the_cells_of_its_turned_shape_when_rotated_and_placed',
      () {
        final piece = LevelMother.fitLevel().pieceSource().next().piece;

        final turned = piece.rotated(1);

        expect(turned.id, piece.id);
        expect(turned.size, 2);
        expect(turned.cells, {LevelMother.at(0, 0), LevelMother.at(0, 1)});
        expect(turned.cellsAt(LevelMother.at(2, 0)), {
          LevelMother.at(2, 0),
          LevelMother.at(2, 1),
        });
      },
    );

    test('should_be_two_pieces_when_two_equal_shapes_have_different_ids', () {
      var source = LevelMother.fitLevel().pieceSource();
      final first = source.next();
      source = first.rest;
      final second = source.next();

      expect(first.piece.cells, second.piece.cells);
      expect(first.piece, isNot(second.piece));
    });

    test('should_refuse_the_piece_when_its_id_is_negative', () {
      final shape = Shape({LevelMother.at(0, 0)}, HexTopology());

      void attempt() => FitPiece(-1, shape);

      expect(attempt, throwsCheck('piece-id'));
    });
  });
}
