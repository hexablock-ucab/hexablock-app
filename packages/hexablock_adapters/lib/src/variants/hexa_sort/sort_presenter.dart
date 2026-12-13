import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../hud_figure.dart';
import '../level_presenter.dart';

/// Hexa Sort for the game screen (C-20, FR-51, FR-54).
///
/// The stack of a tray slot dropped on a cell becomes a [SortMove] (FR-51,
/// SORT-6). The stacks on the board are presented as fills bottom to top with
/// the size of their top block as label; each offered stack is a tray piece
/// of one cell that carries all its tiles, which the player picks or drags;
/// the blocks removed, the score and the moves are the figures of the HUD.
/// With its level ([forLevel]) the blocks read against the goal, the moves
/// tell the next star limit and the stars still in play are shown (spec §6.3).
class SortPresenter implements ILevelPresenter<SortLevel, SortMove, SortState> {
  /// The presenter without a level; it holds no state.
  const SortPresenter() : _level = null;

  const SortPresenter._(SortLevel level) : _level = level;

  final SortLevel? _level;

  @override
  IVariantPresenter<SortMove, SortState> forLevel(SortLevel level) =>
      SortPresenter._(level);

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
      _figures(state),
      phase,
      false,
      false,
      false,
      0,
      TrayUse.pick,
      const ['sortDragStack'],
      summary: _summary(state, phase),
      traySlots: state.tray.capacity,
    );
  }

  List<StatLine> _figures(SortState state) {
    final level = _level;
    if (level == null) {
      return [
        HudFigure.plain('hudBlocks', state.goals),
        HudFigure.score('hudScore', state.score),
        HudFigure.plain('hudMoves', state.moves),
      ];
    }
    final inPlay = level.starsFor(state.moves);
    final limit = level.movesFor(inPlay);
    return [
      HudFigure.goal('hudBlocks', state.goals, level.goal),
      HudFigure.score('hudScore', state.score),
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

  // The result sheet: the goal reached and the moves of three stars, or how
  // many blocks were missing (spec §6.5, §9.3).
  ResultSummary? _summary(SortState state, PhaseKind phase) {
    final level = _level;
    if (level == null || (phase != PhaseKind.won && phase != PhaseKind.lost)) {
      return null;
    }
    final moves = HudFigure.plain('resultMoves', state.moves);
    final blocks = HudFigure.goal('resultBlocks', state.goals, level.goal);
    if (phase == PhaseKind.won) {
      return (
        titleKey: 'winTitle',
        leadKey: level.goal == 1 ? 'winSortLeadOne' : 'winSortLead',
        leadArgs: {'n': level.goal},
        retryKey: 'winAgain',
        score: state.score,
        lines: [
          moves,
          blocks,
          if (level.movesFor(3) case final limit?)
            HudFigure.plain(
              'winThreeStarsWith',
              '',
              noteKey: 'winMovesMax',
              noteArgs: {'n': limit},
            ),
        ],
      );
    }
    final missing = level.goal - state.goals;
    return (
      titleKey: 'sortLoseTitle',
      leadKey: missing == 1 ? 'sortLoseLeadOne' : 'sortLoseLeadMany',
      leadArgs: {'n': missing},
      retryKey: 'overRetry',
      score: state.score,
      lines: [moves, blocks],
    );
  }

  @override
  Notice noticeOf(List<GameEvent> events, SortState state) =>
      (key: '', args: const {});

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];

  @override
  List<List<List<int>>> rowsFilledBy(SortState state, List<List<int>> cells) =>
      const [];
}
