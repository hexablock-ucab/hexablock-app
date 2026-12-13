import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../drop_anchor.dart';
import '../hud_figure.dart';

/// Hexa Lines for the game screen (C-20, FR-32, FR-34).
///
/// A drop becomes a [LinesMove] on the tray piece of that slot, with the
/// middle of the piece on the cell the player chose ([dropAnchor]). Occupied
/// cells are presented by color name, the pieces still in the tray with
/// their slot, cells and color name, and the score, the best score and the
/// streak as the figures of the HUD. The middle of a piece is found on the [ITopology] it
/// receives (C-31).
class LinesPresenter implements IVariantPresenter<LinesMove, LinesState> {
  /// The presenter on the board geometry [topology], which shows the rows
  /// [clearRule] would clear; it holds no state.
  const LinesPresenter(ITopology topology, ILineClearRule<TileColor> clearRule)
    : _topology = topology,
      _clearRule = clearRule;

  final ITopology _topology;
  final ILineClearRule<TileColor> _clearRule;

  @override
  bool understands(PlayerIntent intent) => intent.gesture == Gesture.drop;

  @override
  LinesMove toMove(PlayerIntent intent, LinesState state) {
    final piece = state.offered[intent.slot];
    return (
      slot: intent.slot,
      at: piece == null
          ? Coordinate(intent.cell)
          : dropAnchor(_topology, piece.cells, intent.cell),
    );
  }

  @override
  SessionView present(LinesState state, PhaseKind phase) {
    final board = state.board;
    return SessionView(
      BoardView([
        for (final at in board.coordinates)
          CellView(
            _numbers(at),
            board.isEmptyAt(at) ? const [] : [board.cellAt(at).name],
            '',
            const [],
          ),
      ]),
      [
        for (final entry in state.offered.entries)
          PieceView(entry.key, [
            for (final cell in entry.value.cells) _numbers(cell),
          ], entry.value.color.name),
      ],
      [
        HudFigure.score('hudScore', state.score),
        HudFigure.best('hudBest', state.score),
        HudFigure.plain('hudStreak', _streak(state.streak)),
      ],
      phase,
      false,
      false,
      false,
      0,
      TrayUse.pick,
      const [],
      traySlots: state.trayCapacity,
      streak: state.streak,
      summary: phase == PhaseKind.lost
          ? (
              titleKey: 'overTitle',
              leadKey: 'linesOverLead',
              leadArgs: const {},
              retryKey: 'overNewGame',
              score: state.score,
              lines: [HudFigure.best('resultBest', state.score)],
            )
          : null,
    );
  }

  @override
  Notice noticeOf(List<GameEvent> events, LinesState state) =>
      (key: '', args: const {});

  // A streak counts from its second clearing move (spec §6.3).
  static String _streak(int streak) => streak >= 2 ? '×$streak' : '—';

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];

  @override
  List<List<List<int>>> rowsFilledBy(LinesState state, List<List<int>> cells) =>
      [
        for (final row in _clearRule.rowsFilledBy(state.board, {
          for (final cell in cells) Coordinate(cell),
        }))
          [
            for (final at in row)
              [for (var i = 0; i < at.dimension; i++) at.component(i)],
          ],
      ];
}
