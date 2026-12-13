import '../../core/board/board.dart';
import '../../core/board/tile_color.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/pieces/piece_source.dart';
import '../../core/pieces/tray.dart';
import 'lines_piece.dart';

/// Place the piece of [slot] with its origin at [at] (FR-32).
typedef LinesMove = ({int slot, Coordinate at});

/// The whole immutable state of a Hexa Lines game (FR-31, FR-32, FR-34 to
/// FR-36, FR-16, LINES-3).
///
/// [start] draws the first tray from the source. Each transition returns a
/// new state while preserving invariants. Saved whole for FR-16 through the
/// unnamed constructor and [sourceCursor].
class LinesState {
  /// Builds or restores a state from every field; refuses a tray without
  /// three slots (`tray-slots`, FR-31), negative `score` (`lines-score`), negative `streak` (`lines-streak`),
  /// `cellsPlacedLastMove` outside `0 .. 5` (`lines-cells-placed`), or
  /// negative `linesClearedLastMove` (`lines-cleared`).
  LinesState(
    Board<TileColor> board,
    Tray<LinesPiece> tray,
    int score,
    int streak,
    IPieceSource<LinesPiece> source,
    int cellsPlacedLastMove,
    int linesClearedLastMove,
  ) : _board = board,
      _tray = tray,
      _score = score,
      _streak = streak,
      _source = source,
      _cellsPlacedLastMove = cellsPlacedLastMove,
      _linesClearedLastMove = linesClearedLastMove {
    if (tray.capacity != _traySlots) {
      throw InvalidValueError(
        'a Hexa Lines tray has $_traySlots slots, not ${tray.capacity}',
        'tray-slots',
      );
    }
    if (score < 0) {
      throw InvalidValueError('score $score is below 0', 'lines-score');
    }
    if (streak < 0) {
      throw InvalidValueError('streak $streak is below 0', 'lines-streak');
    }
    if (cellsPlacedLastMove < 0 || cellsPlacedLastMove > _maxCellsPerMove) {
      throw InvalidValueError(
        'cells placed $cellsPlacedLastMove is outside 0 .. $_maxCellsPerMove',
        'lines-cells-placed',
      );
    }
    if (linesClearedLastMove < 0) {
      throw InvalidValueError(
        'lines cleared $linesClearedLastMove is below 0',
        'lines-cleared',
      );
    }
  }

  static const int _maxCellsPerMove = 5;

  /// The pieces the tray offers at once (FR-31).
  static const int _traySlots = 3;

  /// A new game on [board], drawing its first tray from [source], which
  /// gives pieces of [catalog] (LINES-6).
  static LinesState start(
    Board<TileColor> board,
    IPieceSource<LinesPiece> source,
    List<LinesPiece> catalog,
  ) => LinesState(
    board,
    Tray<LinesPiece>.empty(_traySlots),
    0,
    0,
    source,
    0,
    0,
  ).withTrayRefilled(catalog);

  final Board<TileColor> _board;
  final Tray<LinesPiece> _tray;
  final int _score;
  final int _streak;
  final IPieceSource<LinesPiece> _source;
  final int _cellsPlacedLastMove;
  final int _linesClearedLastMove;

  /// The board of placed tile colors.
  Board<TileColor> get board => _board;

  /// The pieces still offered in the tray, keyed by slot.
  Map<int, LinesPiece> get offered => _tray.offered;

  /// How many slots the tray has, the empty ones included.
  int get trayCapacity => _tray.capacity;

  /// The total score so far.
  int get score => _score;

  /// The consecutive moves that cleared at least one line (LINES-3).
  int get streak => _streak;

  /// The cells placed by the last move, for the scoring policy.
  int get cellsPlacedLastMove => _cellsPlacedLastMove;

  /// The lines cleared by the last move, for the scoring policy.
  int get linesClearedLastMove => _linesClearedLastMove;

  /// The generator cursor of the piece source, for saving the game (FR-16).
  int get sourceCursor => _source.cursor;

  /// Whether [slot] holds a piece that fits completely on empty board cells
  /// with its origin at [at] (FR-32).
  bool canPlace(int slot, Coordinate at) =>
      _tray.hasPieceAt(slot) &&
      _board.canPlace(_tray.pieceAt(slot).cellsAt(at));

  /// Whether at least one offered piece fits somewhere on the board (FR-35).
  bool get anyPieceFits => _tray.offered.values.any(_fitsSomewhere);

  bool _fitsSomewhere(LinesPiece piece) {
    for (final target in _board.coordinates) {
      // Any cell of the piece may land on the target: its origin need not
      // be one of its cells, so it may fall outside the board.
      for (final offset in piece.cells) {
        if (_board.canPlace(piece.cellsAt(_originPutting(offset, target)))) {
          return true;
        }
      }
    }
    return false;
  }

  static Coordinate _originPutting(Coordinate offset, Coordinate target) =>
      Coordinate([
        for (var i = 0; i < target.dimension; i++)
          target.component(i) - offset.component(i),
      ]);

  /// The state with the piece at [slot] placed at [at] (FR-32, LINES-7).
  LinesState withPiecePlaced(int slot, Coordinate at) {
    if (!canPlace(slot, at)) {
      throw StateError('piece at slot $slot cannot be placed at $at');
    }
    final piece = _tray.pieceAt(slot);
    final nextBoard = _board.withCells({
      for (final cell in piece.cellsAt(at)) cell: piece.color,
    });
    return LinesState(
      nextBoard,
      _tray.taken(slot),
      _score,
      _streak,
      _source,
      piece.size,
      0,
    );
  }

  /// The state after [lines] cleared [cleared] cells, extending or resetting
  /// the streak (LINES-2, LINES-3).
  LinesState withLinesCleared(
    List<List<Coordinate>> lines,
    Set<Coordinate> cleared,
  ) => LinesState(
    _board.withoutCells(cleared),
    _tray,
    _score,
    lines.isEmpty ? 0 : _streak + 1,
    _source,
    _cellsPlacedLastMove,
    lines.length,
  );

  /// The state with [points] added to the score.
  LinesState withPointsAdded(int points) => LinesState(
    _board,
    _tray,
    _score + points,
    _streak,
    _source,
    _cellsPlacedLastMove,
    _linesClearedLastMove,
  );

  /// The state with the tray refilled when all three slots were used
  /// (FR-31), with at least one piece that fits on the board while [catalog]
  /// has one (LINES-6).
  LinesState withTrayRefilled(List<LinesPiece> catalog) {
    if (!_tray.isEmpty) {
      return this;
    }
    final refill = catalog.any(_fitsSomewhere)
        ? _tray.refilledWithOneThat(_fitsSomewhere, _source)
        : _tray.refilled(_source);
    return LinesState(
      _board,
      refill.tray,
      _score,
      _streak,
      refill.source,
      _cellsPlacedLastMove,
      _linesClearedLastMove,
    );
  }
}
