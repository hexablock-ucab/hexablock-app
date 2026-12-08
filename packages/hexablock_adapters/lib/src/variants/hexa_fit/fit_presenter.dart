import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../drop_anchor.dart';

/// Hexa Fit for the game screen (C-20, FR-41, FR-42, FR-44).
///
/// A drop places the tray piece of that slot with its middle on the chosen
/// cell ([dropAnchor]), a lift removes the piece on
/// that cell and a rotate turns the piece of that slot one step. Covered
/// cells are presented by piece (`piece-<id>`), the free pieces in their
/// orientation, and the moves as a statistic. The slot of a piece is its id.
/// The middle of a piece is found on the [ITopology] it receives (C-31).
class FitPresenter implements IVariantPresenter<FitMove, FitState> {
  /// The presenter on the board geometry [topology]; it holds no state.
  const FitPresenter(ITopology topology) : _topology = topology;

  final ITopology _topology;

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
        Gesture.drop => PlaceFitPiece(
          intent.slot,
          _anchor(state, intent.slot, intent.cell),
        ),
        Gesture.rotate => RotateFitPiece(intent.slot, 1),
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
        for (final piece in state.freePieces)
          PieceView(piece.id, [
            for (final cell in piece.cells) _numbers(cell),
          ], _key(piece.id)),
      ],
      [(labelKey: 'statMoves', value: '${state.moves}')],
      phase,
      false,
      false,
      false,
      0,
      TrayUse.pickAndRotate,
      const [],
    );
  }

  /// The piece on [cell], or -1 when the cell holds none, so the move is
  /// refused by its own validation.
  static int _pieceAt(FitState state, List<int> cell) {
    final at = Coordinate(cell);
    final board = state.board;
    return board.contains(at) && !board.isEmptyAt(at) ? board.cellAt(at) : -1;
  }

  Coordinate _anchor(FitState state, int slot, List<int> cell) {
    for (final piece in state.freePieces) {
      if (piece.id == slot) {
        return dropAnchor(_topology, piece.cells, cell);
      }
    }
    return Coordinate(cell);
  }

  static String _key(int piece) => 'piece-$piece';

  @override
  Notice noticeOf(List<GameEvent> events, FitState state) =>
      (key: '', args: const {});

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
