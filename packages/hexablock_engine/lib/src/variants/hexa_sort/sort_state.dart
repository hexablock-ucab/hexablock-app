import '../../core/board/board.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/pieces/piece_source.dart';
import '../../core/pieces/tray.dart';
import 'color_stack.dart';
import 'top_block.dart';

/// One Hexa Sort move: place the stack of tray [slot] on an empty cell [at]
/// (FR-51, SORT-6).
typedef SortMove = ({int slot, Coordinate at});

/// The state of a Hexa Sort game (FR-51, FR-53, FR-54, FR-16, SORT-5 to
/// SORT-7, SCORE-1).
///
/// The board of stacks, the tray of three stacks and its source, the goals,
/// the moves, the score, the cell of the last placed stack and the blocks the
/// last cascade removed. Each transition returns a new state; goals, moves
/// and score only grow.
class SortState {
  SortState._(
    Board<ColorStack> board,
    Tray<ColorStack> tray,
    IPieceSource<ColorStack> source,
    int goals,
    int moves,
    int score,
    Coordinate? lastPlaced,
    List<TopBlock> lastRemoved,
  ) : _board = board,
      _tray = tray,
      _source = source,
      _goals = goals,
      _moves = moves,
      _score = score,
      _lastPlaced = lastPlaced,
      _lastRemoved = List.unmodifiable(lastRemoved);

  /// Restores a saved state (FR-16, NFR-05); refuses a [tray] without three
  /// slots (`tray-slots`), negative [goals] (`sort-goals`), negative [moves]
  /// (`sort-moves`), or negative [score] (`sort-score`).
  factory SortState.restore(
    Board<ColorStack> board,
    Tray<ColorStack> tray,
    IPieceSource<ColorStack> source,
    int goals,
    int moves,
    int score,
  ) {
    if (tray.capacity != _traySlots) {
      throw InvalidValueError(
        'a Hexa Sort tray has $_traySlots slots, not ${tray.capacity}',
        'tray-slots',
      );
    }
    if (goals < 0) {
      throw InvalidValueError('goals $goals is below 0', 'sort-goals');
    }
    if (moves < 0) {
      throw InvalidValueError('moves $moves is below 0', 'sort-moves');
    }
    if (score < 0) {
      throw InvalidValueError('score $score is below 0', 'sort-score');
    }
    return SortState._(
      board,
      tray,
      source,
      goals,
      moves,
      score,
      null,
      const [],
    );
  }

  /// A new game on [board]: the tray offers the first three stacks of
  /// [source], slot 0 first.
  static SortState start(
    Board<ColorStack> board,
    IPieceSource<ColorStack> source,
  ) {
    final refill = Tray<ColorStack>.empty(_traySlots).refilled(source);
    return SortState._(
      board,
      refill.tray,
      refill.source,
      0,
      0,
      0,
      null,
      const [],
    );
  }

  /// The stacks the tray offers at once (SORT-6).
  static const int _traySlots = 3;

  final Board<ColorStack> _board;
  final Tray<ColorStack> _tray;
  final IPieceSource<ColorStack> _source;
  final int _goals;
  final int _moves;
  final int _score;
  final Coordinate? _lastPlaced;
  final List<TopBlock> _lastRemoved;

  /// The board of stacks.
  Board<ColorStack> get board => _board;

  /// The stacks the tray still offers, keyed by slot.
  Map<int, ColorStack> get offered => _tray.offered;

  /// The tray with its empty slots, for saving the game (FR-16).
  Tray<ColorStack> get tray => _tray;

  /// The generator cursor of the tray source, for saving the game (FR-16).
  int get sourceCursor => _source.cursor;

  /// The blocks of 10 or more removed so far (FR-53).
  int get goals => _goals;

  /// The stacks placed so far (SORT-7).
  int get moves => _moves;

  /// The points so far (SCORE-1).
  int get score => _score;

  /// The tiles the last cascade removed, for the scoring policy.
  int get tilesRemovedLastMove =>
      _lastRemoved.fold(0, (sum, block) => sum + block.size);

  /// Whether tray [slot] still holds a stack.
  bool hasStackAt(int slot) => _tray.hasPieceAt(slot);

  /// Whether a stack can go on [at]: a cell of the board, empty.
  bool canPlaceAt(Coordinate at) => _board.isEmptyAt(at);

  /// Whether the board has an empty cell left (SORT-5).
  bool get hasEmptyCell => !_board.isFull;

  /// The cell of the stack placed last; where the cascade starts.
  Coordinate get lastPlaced =>
      _lastPlaced ?? (throw StateError('no stack was placed yet'));

  /// The stack of tray [slot] placed on [at]: one move more, and the slot
  /// stays empty until the three are used. Refuses a [slot] where [hasStackAt]
  /// is false (check `sort-slot`) and a cell where [canPlaceAt] is false
  /// (check `sort-cell`), so a stack is never overwritten; the rules ask
  /// first.
  SortState withStackPlaced(int slot, Coordinate at) {
    if (!hasStackAt(slot)) {
      throw InvalidValueError('tray slot $slot holds no stack', 'sort-slot');
    }
    if (!canPlaceAt(at)) {
      throw InvalidValueError(
        'a stack cannot go on $at: it is off the board or holds a stack',
        'sort-cell',
      );
    }
    return SortState._(
      _board.withCell(at, _tray.pieceAt(slot)),
      _tray.taken(slot),
      _source,
      _goals,
      _moves + 1,
      _score,
      at,
      const [],
    );
  }

  /// The state with three new stacks in the tray when the three were used
  /// (SORT-6, as FR-31); otherwise this state.
  SortState withTrayRefilled() {
    if (!_tray.isEmpty) {
      return this;
    }
    final refill = _tray.refilled(_source);
    return SortState._(
      _board,
      refill.tray,
      refill.source,
      _goals,
      _moves,
      _score,
      _lastPlaced,
      _lastRemoved,
    );
  }

  /// The [board] after a cascade that [removed] those blocks, each a goal.
  SortState withCascade(Board<ColorStack> board, List<TopBlock> removed) =>
      SortState._(
        board,
        _tray,
        _source,
        _goals + removed.length,
        _moves,
        _score,
        _lastPlaced,
        removed,
      );

  /// The score with [points] more; refuses negative points, because the
  /// score only grows (check `sort-points`).
  SortState withPointsAdded(int points) {
    if (points < 0) {
      throw InvalidValueError(
        '$points points would lower the score',
        'sort-points',
      );
    }
    return SortState._(
      _board,
      _tray,
      _source,
      _goals,
      _moves,
      _score + points,
      _lastPlaced,
      _lastRemoved,
    );
  }
}
