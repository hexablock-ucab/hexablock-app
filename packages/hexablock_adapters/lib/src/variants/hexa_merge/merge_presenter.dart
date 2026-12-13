import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../hud_figure.dart';

/// Hexa Merge for the game screen (C-20, FR-61, FR-64, FR-65).
///
/// A swipe becomes a [MergeMove] in that direction. Occupied cells are
/// presented with `'merge-<value>'` fills and `'<value>'` labels, there is
/// no tray, the hint tells how to swipe, the figures of the HUD report the
/// score, the best score and the highest tile, with the target under it once
/// reached; the first time the target forms, [noticeOf]
/// tells the player its configured value.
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
        HudFigure.score('hudScore', state.score),
        HudFigure.best('hudBest', state.score),
        state.targetReached
            ? HudFigure.plain(
                'hudHighest',
                _highest(board),
                noteKey: 'hudTarget',
                noteArgs: {'n': state.target.value},
              )
            : HudFigure.plain('hudHighest', _highest(board)),
      ],
      phase,
      false,
      false,
      false,
      0,
      TrayUse.none,
      const ['mergeSwipe', 'mergeRule'],
      summary: phase == PhaseKind.lost
          ? (
              titleKey: 'overTitle',
              leadKey: 'mergeOverLead',
              leadArgs: const {},
              retryKey: 'overNewGame',
              score: state.score,
              lines: [
                HudFigure.plain('resultHighest', _highest(board)),
                HudFigure.best('resultBest', state.score),
              ],
            )
          : null,
    );
  }

  /// The first time the target tile forms, the player is told its value,
  /// which the factory configures (MERGE-1, FR-64).
  @override
  Notice noticeOf(List<GameEvent> events, MergeState state) =>
      events.any((event) => event.kind == _targetReached)
      ? (key: 'mergeReachedTitle', args: {'target': state.target.value})
      : (key: '', args: const {});

  static final String _targetReached = EffectKind.targetReached.id;

  // The highest tile on the board, 0 on an empty board.
  static int _highest(Board<NumberTile> board) => board.coordinates
      .where((at) => !board.isEmptyAt(at))
      .fold(0, (top, at) => math.max(top, board.cellAt(at).value));

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];

  @override
  List<List<List<int>>> rowsFilledBy(MergeState state, List<List<int>> cells) =>
      const [];
}
