import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Hexa Sort for the game screen (C-20, FR-51, FR-54).
///
/// The stack of a tray slot dropped on a cell becomes a [SortMove] (FR-51,
/// SORT-6). The stacks on the board are presented as fills bottom to top with
/// the size of their top block as label; each offered stack is a tray piece
/// of one cell that carries all its tiles, which the player picks or drags;
/// the goals, the score and the moves are statistics.
class SortPresenter implements IVariantPresenter<SortMove, SortState> {
  /// The presenter; it holds no state.
  const SortPresenter();

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.drop;

  @override
  SortMove toMove(PlayerIntent intent, SortState state) =>
      (slot: intent.slot, at: Coordinate(intent.cell));

  @override
  SessionView present(SortState state, PhaseKind phase) {
    final board = state.board;
    return SessionView(
      BoardView([
        for (final at in board.coordinates)
          board.isEmptyAt(at)
              ? CellView(_numbers(at), const [], '', const [])
              : CellView(
                  _numbers(at),
                  [for (final color in board.cellAt(at).tiles) color.name],
                  '${board.cellAt(at).topBlock.size}',
                  const [],
                ),
      ]),
      [
        for (final MapEntry(key: slot, value: stack) in state.offered.entries)
          PieceView(
            slot,
            const [
              [0, 0],
            ],
            stack.topBlock.color.name,
            false,
            false,
            [for (final color in stack.tiles) color.name],
          ),
      ],
      [
        (labelKey: 'statGoals', value: '${state.goals}'),
        (labelKey: 'statScore', value: '${state.score}'),
        (labelKey: 'statMovesShort', value: '${state.moves}'),
      ],
      phase,
      false,
      false,
      false,
      0,
      TrayUse.pick,
      const ['sortDragStack'],
    );
  }

  @override
  Notice noticeOf(List<GameEvent> events, SortState state) =>
      (key: '', args: const {});

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
