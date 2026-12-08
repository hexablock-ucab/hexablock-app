import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Hexa Merge for the game screen (C-20, FR-61, FR-64, FR-65).
///
/// A swipe becomes a [MergeMove] in that direction. Occupied cells are
/// presented with `'merge-<value>'` fills and `'<value>'` labels, the tray is
/// empty, and the statistics report the score and, once reached, the target
/// notice.
class MergePresenter implements IVariantPresenter<MergeMove, MergeState> {
  /// The presenter; it holds no state.
  const MergePresenter();

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.swipe;

  @override
  MergeMove toMove(PlayerIntent intent, MergeState state) =>
      (direction: intent.direction);

  @override
  SessionView present(MergeState state, PhaseKind phase) {
    final board = state.board;
    return SessionView(
      BoardView([
        for (final at in board.coordinates)
          CellView(
            _numbers(at),
            board.isEmptyAt(at)
                ? const []
                : ['merge-${board.cellAt(at).value}'],
            board.isEmptyAt(at) ? '' : '${board.cellAt(at).value}',
            const [],
          ),
      ]),
      const [],
      [
        (labelKey: 'statScore', value: '${state.score}'),
        if (state.targetReached)
          (labelKey: 'mergeTarget', value: '${state.target.value}'),
      ],
      phase,
      false,
      false,
      false,
      0,
    );
  }

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
