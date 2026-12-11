import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../hud_figure.dart';

/// Hexa Sort for the game screen (C-20, FR-51, FR-54).
///
/// A tap, or a drop or lift of the offered stack (the game screen treats a
/// lone tray piece as picked), becomes a [SortMove] on that cell; the stacks are presented as fills bottom to
/// top with the size of their top block as label, the offered stack as the
/// given tray piece with the hint to tap an empty cell, and the blocks
/// removed, the score and the moves as the figures of the HUD. With its
/// level ([forLevel]) the blocks read against the goal, the moves tell the
/// next star limit and the stars still in play are shown (spec §6.3).
class SortPresenter implements IVariantPresenter<SortMove, SortState> {
  /// The presenter without a level; it holds no state.
  const SortPresenter() : _level = null;

  const SortPresenter._(SortLevel level) : _level = level;

  final SortLevel? _level;

  /// The presenter of a game of [level].
  SortPresenter forLevel(SortLevel level) => SortPresenter._(level);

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
      _figures(state),
      phase,
      false,
      false,
      false,
      0,
      TrayUse.given,
      const ['sortTapEmpty'],
    );
  }

  List<StatLine> _figures(SortState state) {
    final level = _level;
    if (level == null) {
      return [
        HudFigure.plain('hudBlocks', state.goals),
        HudFigure.plain('hudScore', state.score),
        HudFigure.plain('hudMoves', state.moves),
      ];
    }
    final inPlay = level.starsFor(state.moves);
    final limit = level.movesFor(inPlay);
    return [
      HudFigure.goal('hudBlocks', state.goals, level.goal),
      HudFigure.plain('hudScore', state.score),
      limit == null
          ? HudFigure.plain(
              'hudMoves',
              state.moves,
              noteKey: 'hudLastStar',
              noteArgs: {'k': inPlay},
            )
          : HudFigure.plain(
              'hudMoves',
              state.moves,
              noteKey: 'hudNextStar',
              noteArgs: {'k': inPlay, 'n': limit},
            ),
      HudFigure.stars('hudStars', inPlay),
    ];
  }

  @override
  Notice noticeOf(List<GameEvent> events, SortState state) =>
      (key: '', args: const {});

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
