import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../drop_anchor.dart';

/// Hexa Fit for the game screen (C-20, FR-40, FR-41, FR-42, FR-44, FIT-8).
///
/// A drop places a free tray piece or relocates a placed piece with its middle
/// on the chosen cell ([dropAnchor]), a lift removes the piece on that cell,
/// and a rotate turns the piece of that slot by signed steps. Covered cells
/// are presented by piece (`piece-<id>`), all level pieces appear in the tray
/// in their current orientation (placed ones marked `isPlaced`), and the moves
/// appear as a statistic. The slot of a piece is its id.
class FitPresenter implements IVariantPresenter<FitMove, FitState> {
  /// The presenter; it holds no state.
  const FitPresenter();

  static const Set<Gesture> _gestures = {
    Gesture.drop,
    Gesture.lift,
    Gesture.rotate,
  };

  @override
  bool understands(PlayerIntent intent) => _gestures.contains(intent.gesture);

  @override
  FitMove toMove(PlayerIntent intent, FitState state) =>
      switch (intent.gesture) {
        Gesture.drop =>
          state.isPlaced(intent.slot)
              ? RelocateFitPiece(
                  intent.slot,
                  _anchor(state, intent.slot, intent.cell),
                )
              : PlaceFitPiece(
                  intent.slot,
                  _anchor(state, intent.slot, intent.cell),
                ),
        Gesture.rotate => RotateFitPiece(intent.slot, intent.steps),
        _ => RemoveFitPiece(_pieceAt(state, intent.cell)),
      };

  @override
  SessionView present(FitState state, PhaseKind phase) {
    final board = state.board;
    return SessionView(
      BoardView([
        for (final at in board.coordinates)
          CellView(
            _numbers(at),
            board.isEmptyAt(at) ? const [] : [_key(board.cellAt(at))],
            '',
            const [],
          ),
      ]),
      [
        for (final piece in state.pieces)
          PieceView(
            piece.id,
            [for (final cell in piece.cells) _numbers(cell)],
            _key(piece.id),
            state.isPlaced(piece.id),
            !state.isPlaced(piece.id),
          ),
      ],
      [(labelKey: 'statMoves', value: '${state.moves}')],
      phase,
      false,
      false,
      false,
      0,
    );
  }

  /// The piece on [cell], or -1 when the cell holds none, so the move is
  /// refused by its own validation.
  static int _pieceAt(FitState state, List<int> cell) {
    final at = Coordinate(cell);
    final board = state.board;
    return board.contains(at) && !board.isEmptyAt(at) ? board.cellAt(at) : -1;
  }

  static Coordinate _anchor(FitState state, int slot, List<int> cell) {
    for (final piece in state.pieces) {
      if (piece.id == slot) {
        return dropAnchor(piece.cells, cell);
      }
    }
    return Coordinate(cell);
  }

  static String _key(int piece) => 'piece-$piece';

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
