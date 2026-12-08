import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Hexa Sort for the game screen (C-20, FR-51, FR-54).
///
/// A tap, or a drop or lift of the offered stack (the game screen treats a
/// lone tray piece as picked), becomes a [SortMove] on that cell; the stacks are presented as fills bottom to
/// top with the size of their top block as label, the offered stack as the
/// given tray piece with the hint to tap an empty cell, and the goals, the
/// score and the moves as statistics.
class SortPresenter implements IVariantPresenter<SortMove, SortState> {
  /// The presenter; it holds no state.
  const SortPresenter();

  static const Set<Gesture> _gestures = {
    Gesture.tap,
    Gesture.drop,
    Gesture.lift,
  };

  @override
  bool understands(PlayerIntent intent) => _gestures.contains(intent.gesture);

  @override
  SortMove toMove(PlayerIntent intent, SortState state) =>
      (at: Coordinate(intent.cell));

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
        PieceView(0, const [
          [0, 0],
        ], state.offered.topBlock.color.name),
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
      TrayUse.given,
      const ['sortTapEmpty'],
    );
  }

  @override
  Notice noticeOf(List<GameEvent> events, SortState state) =>
      (key: '', args: const {});

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
