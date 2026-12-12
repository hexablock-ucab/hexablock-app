import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/lines_mother.dart';

void main() {
  group('Hexa Lines invariants and components (S1, S2)', () {
    test('should_refuse_a_lines_piece_when_its_shape_exceeds_five_cells', () {
      const sixCells = [
        [0, 0],
        [1, 0],
        [2, 0],
        [3, 0],
        [4, 0],
        [5, 0],
      ];

      LinesPiece creating() => LinesMother.piece(sixCells);

      expect(creating, throwsCheck('lines-piece-size'));
    });

    test('should_keep_shape_size_color_and_translated_cells_when_a_piece_is_created', () {
      final piece = LinesMother.bar3(color: TileColor.cyan);

      final placed = piece.cellsAt(BoardMother.at(1, -2));

      expect(piece.color, TileColor.cyan);
      expect(piece.size, 3);
      expect(piece.cells, {
        BoardMother.at(0, 0),
        BoardMother.at(1, 0),
        BoardMother.at(2, 0),
      });
      expect(placed, {
        BoardMother.at(1, -2),
        BoardMother.at(2, -2),
        BoardMother.at(3, -2),
      });
    });

    test('should_refuse_a_catalog_recipe_when_the_catalog_is_empty', () {
      const empty = <LinesPiece>[];

      CatalogRecipe creating() => LinesMother.recipe(empty);

      expect(creating, throwsCheck('catalog-empty'));
    });

    test('should_refuse_a_tray_when_it_does_not_have_three_slots', () {
      final twoSlots = <LinesPiece?>[
        LinesMother.monomino(),
        LinesMother.domino(),
      ];

      LinesState creating() =>
          LinesMother.rawState(withTray: LinesMother.tray(twoSlots));

      expect(creating, throwsCheck('tray-slots'));
    });

    test('should_leave_a_taken_slot_empty_until_all_three_are_used_when_pieces_are_taken', () {
      final tray = LinesMother.tray([
        LinesMother.monomino(),
        LinesMother.domino(),
        LinesMother.bar3(),
      ]).taken(0);

      final afterTwo = tray.taken(2);

      expect(afterTwo.hasPieceAt(0), isFalse);
      expect(afterTwo.hasPieceAt(1), isTrue);
      expect(afterTwo.hasPieceAt(2), isFalse);
      expect(afterTwo.isEmpty, isFalse);
      expect(afterTwo.offered.keys, [1]);
      expect(afterTwo.pieceAt(1).size, 2);
    });

    test('should_throw_state_error_when_reading_an_empty_tray_slot', () {
      final tray = LinesMother.tray([null, LinesMother.domino(), null]);

      LinesPiece reading() => tray.pieceAt(0);

      expect(reading, throwsStateError);
    });

    test('should_throw_state_error_when_taking_an_empty_tray_slot', () {
      final tray = LinesMother.tray([null, LinesMother.domino(), null]);

      Tray<LinesPiece> taking() => tray.taken(0);

      expect(taking, throwsStateError);
    });

    test('should_refuse_a_lines_state_when_the_score_is_negative', () {
      const negativeScore = -1;

      LinesState creating() => LinesMother.rawState(score: negativeScore);

      expect(creating, throwsCheck('lines-score'));
    });

    test('should_refuse_a_lines_state_when_the_streak_is_negative', () {
      const negativeStreak = -1;

      LinesState creating() => LinesMother.rawState(streak: negativeStreak);

      expect(creating, throwsCheck('lines-streak'));
    });

    test('should_refuse_a_lines_state_when_cells_placed_exceeds_five', () {
      const sixPlaced = 6;

      LinesState creating() =>
          LinesMother.rawState(cellsPlacedLastMove: sixPlaced);

      expect(creating, throwsCheck('lines-cells-placed'));
    });

    test('should_refuse_a_lines_state_when_lines_cleared_is_negative', () {
      const negativeLines = -1;

      LinesState creating() =>
          LinesMother.rawState(linesClearedLastMove: negativeLines);

      expect(creating, throwsCheck('lines-cleared'));
    });
  });
}
