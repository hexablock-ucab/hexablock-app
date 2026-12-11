import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/theme/onix_motion.dart';

import '../support/app_test_api.dart';

const List<List<int>> _fitLevel1Figure = [
  [0, 0],
  [1, 0],
  [1, -1],
  [0, -1],
  [-1, 0],
  [-1, 1],
  [0, 1],
];

const List<List<int>> _fitLevel1Piece0 = [
  [0, 0],
  [1, -1],
  [0, -1],
];

const List<List<int>> _fitLevel1Piece1 = [
  [0, 0],
  [0, 1],
  [1, 1],
  [2, 0],
];

void main() {
  testWidgets(
    'should_place_all_three_pieces_and_refill_tray_when_dragged_in_hexa_lines',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');

      await app.whenThePlayerDragsTrayPieceToBoardOffset(
        0,
        const Offset(-80, -20),
      );
      app.thenTrayPieceIsGone(0);
      await app.whenThePlayerDragsTrayPieceToBoardOffset(
        1,
        const Offset(0, 44),
      );
      app.thenTrayPieceIsGone(1);
      await app.whenThePlayerDragsTrayPieceToBoardOffset(
        2,
        const Offset(80, 95),
      );

      app
        ..thenTheStatIsNot('hudScore', '0')
        ..thenTrayPieceIsShown(0)
        ..thenTrayPieceIsShown(1)
        ..thenTrayPieceIsShown(2);
    },
  );

  testWidgets(
    'should_show_floating_piece_while_dragging_and_return_when_dropped_off_board',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');

      final gesture = await app.whenThePlayerHoldsAndDragsTrayPiece(
        0,
        const Offset(0, -140),
      );
      app.thenDraggedPieceOverlayIsShown();
      await gesture.moveBy(const Offset(0, 130));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.up();
      await tester.pumpAndSettle();

      app
        ..thenDraggedPieceOverlayIsGone()
        ..thenTrayPieceIsShown(0)
        ..thenTheStatShows('hudScore', '0');
    },
  );

  testWidgets(
    'should_hold_the_piece_above_the_finger_at_board_scale_when_the_player_lifts_it',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');

      final gesture = await app.whenThePlayerHoldsAndDragsTrayPiece(
        0,
        const Offset(0, -140),
      );
      await tester.pump(OnixMotion.lift);

      app.thenTheLiftedPieceIsAboveTheFinger(app.finger);
      await gesture.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'should_reject_and_animate_back_to_tray_when_piece_is_dragged_onto_occupied_cells',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenThePlayerDragsTrayPieceToCell(
        1,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece1,
        timed: true,
      );

      app
        ..thenDraggedPieceOverlayIsGone()
        ..thenTheStatShows('hudMoves', '1')
        ..thenPieceRotationIsEnabled(1);
    },
  );

  testWidgets(
    'should_show_all_level_pieces_and_rotate_left_and_right_when_playing_hexa_fit',
    (tester) async {
      final app = AppTestApi(tester)
          .givenAFreshInstallation()
          .givenASmallPhone();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      app
        ..thenTrayPieceIsShown(0)
        ..thenTrayPieceIsShown(1)
        ..thenPieceRotationIsEnabled(0)
        ..thenPieceRotationIsEnabled(1);

      await app.whenThePlayerRotatesPieceLeft(0);
      await app.whenThePlayerRotatesPieceRight(0);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      app
        ..thenTheStatShows('hudMoves', '3')
        ..thenTrayPieceIsShown(0)
        ..thenTrayPieceIsShown(1)
        ..thenPieceRotationIsDisabled(0)
        ..thenPieceRotationIsEnabled(1)
        ..thenNothingOverflows();
    },
  );

  testWidgets(
    'should_relocate_placed_piece_in_one_move_and_undo_in_one_step_when_dragged_in_hexa_fit',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenThePlayerDragsPlacedPieceBetweenCells(
        const [0, -1],
        const [0, 0],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );
      app
        ..thenTheStatShows('hudMoves', '2')
        ..thenPieceRotationIsDisabled(0);

      await app.whenThePlayerTapsUndo();
      app
        ..thenTheStatShows('hudMoves', '2')
        ..thenPieceRotationIsDisabled(0)
        ..thenRedoIsEnabled();

      await app.whenThePlayerTapsRedo();
      app
        ..thenTheStatShows('hudMoves', '2')
        ..thenPieceRotationIsDisabled(0);
    },
  );

  testWidgets(
    'should_keep_position_without_counting_move_when_placed_piece_is_dropped_where_it_does_not_fit',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenThePlayerDragsPlacedPieceBetweenCells(
        const [0, -1],
        const [1, 0],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      app
        ..thenDraggedPieceOverlayIsGone()
        ..thenTheStatShows('hudMoves', '1')
        ..thenPieceRotationIsDisabled(0);
    },
  );

  testWidgets(
    'should_remove_placed_piece_to_tray_in_one_move_when_dragged_off_board_onto_tray',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenThePlayerDragsPlacedPieceToTray(
        const [0, -1],
        0,
        figure: _fitLevel1Figure,
      );

      app
        ..thenTheStatShows('hudMoves', '2')
        ..thenPieceRotationIsEnabled(0);
    },
  );

  testWidgets(
    'should_remove_placed_piece_in_one_move_when_dropped_away_from_the_figure',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenThePlayerDragsPlacedPieceOffTheFigure(const [
        0,
        -1,
      ], figure: _fitLevel1Figure);

      app
        ..thenTheStatShows('hudMoves', '2')
        ..thenPieceRotationIsEnabled(0);
    },
  );

  testWidgets(
    'should_keep_the_piece_without_counting_a_move_when_the_drag_is_cancelled',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenTheTouchIsCancelledWhileDraggingAPlacedPiece(
        const [0, -1],
        0,
        figure: _fitLevel1Figure,
      );

      app
        ..thenDraggedPieceOverlayIsGone()
        ..thenTheStatShows('hudMoves', '1')
        ..thenPieceRotationIsDisabled(0);
    },
  );

  testWidgets(
    'should_move_the_piece_under_the_finger_when_the_first_motion_leaves_it',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-fit');
      await app.whenThePlayerPicksTheLevel(1);
      await app.whenThePlayerDragsTrayPieceToCell(
        0,
        const [0, -1],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      await app.whenThePlayerFlicksPlacedPieceBetweenCells(
        const [0, -1],
        const [0, 0],
        figure: _fitLevel1Figure,
        pieceCells: _fitLevel1Piece0,
      );

      app.thenTheStatShows('hudMoves', '2');
    },
  );
}
