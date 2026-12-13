import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../drop_anchor.dart';
import '../hud_figure.dart';
import '../level_presenter.dart';

/// Hexa Fit for the game screen (C-20, FR-40 to FR-42, FR-44, FIT-2, FIT-8).
///
/// A drop places a free piece or relocates a placed piece with its middle on
/// the chosen cell ([dropAnchor]), a lift removes the piece on that cell and a
/// rotate turns an off-board piece by the requested signed steps. Covered
/// cells are presented by piece (`piece-<id>`), every piece of the level is
/// shown in the tray in its current orientation (attenuated when placed,
/// rotatable only while off the board), and the moves are shown as a
/// figure of the HUD; with its level ([forLevel]) the moves and the time
/// show their pars and the stars still in play are shown (spec §6.3). The slot of a piece is its id. The middle of a piece is found on
/// the [ITopology] it receives (C-31).
class FitPresenter implements ILevelPresenter<FitLevel, FitMove, FitState> {
  /// The presenter on the board geometry [topology]; it holds no state.
  const FitPresenter(ITopology topology) : _topology = topology, _level = null;

  const FitPresenter._(ITopology topology, FitLevel level)
    : _topology = topology,
      _level = level;

  final ITopology _topology;
  final FitLevel? _level;

  @override
  IVariantPresenter<FitMove, FitState> forLevel(FitLevel level) =>
      FitPresenter._(_topology, level);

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
    final playing = phase == PhaseKind.playing;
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
            playing && !state.isPlaced(piece.id),
          ),
      ],
      _figures(state),
      phase,
      false,
      false,
      false,
      0,
      TrayUse.pickAndRotate,
      const [],
      summary: phase == PhaseKind.won ? _summary(state) : null,
    );
  }

  // The time star stays in play until the clock passes the par; the screen
  // counts the clock, so the figure carries the par as its clock limit.
  List<StatLine> _figures(FitState state) {
    final level = _level;
    if (level == null) {
      return [HudFigure.plain('hudMoves', state.moves)];
    }
    return [
      HudFigure.plain(
        'hudMoves',
        state.moves,
        noteKey: 'hudPar',
        noteArgs: {'n': '${level.parMoves}'},
      ),
      HudFigure.clock(
        'hudTime',
        noteKey: 'hudPar',
        noteArgs: {'n': HudFigure.time(level.parSeconds)},
      ),
      HudFigure.stars(
        'hudStars',
        level.starsFor(state.moves, 0),
        clockLimit: level.parSeconds,
      ),
    ];
  }

  // The result sheet: the moves and the time, each against its par.
  ResultSummary _summary(FitState state) => (
    titleKey: 'winTitle',
    leadKey: 'winFitLead',
    leadArgs: const {},
    retryKey: 'winAgain',
    score: null,
    lines: [
      HudFigure.plain(
        'resultMoves',
        state.moves,
        noteKey: _level == null ? '' : 'hudPar',
        noteArgs: {'n': '${_level?.parMoves}'},
      ),
      HudFigure.clock(
        'resultTime',
        noteKey: _level == null ? '' : 'hudPar',
        noteArgs: {'n': HudFigure.time(_level?.parSeconds ?? 0)},
      ),
    ],
  );

  /// The piece on [cell], or -1 when the cell holds none, so the move is
  /// refused by its own validation.
  static int _pieceAt(FitState state, List<int> cell) {
    final at = Coordinate(cell);
    final board = state.board;
    return board.contains(at) && !board.isEmptyAt(at) ? board.cellAt(at) : -1;
  }

  Coordinate _anchor(FitState state, int slot, List<int> cell) {
    for (final piece in state.pieces) {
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

  @override
  List<List<List<int>>> rowsFilledBy(FitState state, List<List<int>> cells) =>
      const [];
}
