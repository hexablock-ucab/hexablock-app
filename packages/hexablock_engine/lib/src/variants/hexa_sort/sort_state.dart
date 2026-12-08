import '../../core/board/board.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/pieces/piece_source.dart';
import 'color_stack.dart';
import 'top_block.dart';

/// One Hexa Sort move: place the offered stack on an empty cell (FR-51).
typedef SortMove = ({Coordinate at});

/// The state of a Hexa Sort game (FR-51, FR-53, FR-54, FR-16, SORT-5 to
/// SORT-7, SCORE-1).
///
/// The board of stacks, the offered stack, the tray, the goals, the moves,
/// the score, the cell of the last placed stack and the blocks the last
/// cascade removed. Each transition returns a new state; goals, moves and
/// score only grow.
class SortState {
  SortState._(
    Board<ColorStack> board,
    ColorStack offered,
    IPieceSource<ColorStack> source,
    int goals,
    int moves,
    int score,
    Coordinate? lastPlaced,
    List<TopBlock> lastRemoved,
  ) : _board = board,
      _offered = offered,
      _source = source,
      _goals = goals,
      _moves = moves,
      _score = score,
      _lastPlaced = lastPlaced,
      _lastRemoved = List.unmodifiable(lastRemoved);

  /// Restores a saved state (FR-16, NFR-05); refuses negative [goals]
  /// (`sort-goals`), negative [moves] (`sort-moves`), or negative [score]
  /// (`sort-score`).
  factory SortState.restore(
    Board<ColorStack> board,
    ColorStack offered,
    IPieceSource<ColorStack> source,
    int goals,
    int moves,
    int score,
  ) {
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
      offered,
      source,
      goals,
      moves,
      score,
      null,
      const [],
    );
  }

  /// A new game on [board]: the first stack of [source] is offered.
  static SortState start(
    Board<ColorStack> board,
    IPieceSource<ColorStack> source,
  ) {
    final draw = source.next();
    return SortState._(board, draw.piece, draw.rest, 0, 0, 0, null, const []);
  }

  final Board<ColorStack> _board;
  final ColorStack _offered;
  final IPieceSource<ColorStack> _source;
  final int _goals;
  final int _moves;
  final int _score;
  final Coordinate? _lastPlaced;
  final List<TopBlock> _lastRemoved;

  /// The board of stacks.
  Board<ColorStack> get board => _board;

  /// The stack the tray offers.
  ColorStack get offered => _offered;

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

  /// Whether a stack can go on [at]: a cell of the board, empty.
  bool canPlaceAt(Coordinate at) => _board.isEmptyAt(at);

  /// Whether the board has an empty cell left (SORT-5).
  bool get hasEmptyCell => !_board.isFull;

  /// The cell of the stack placed last; where the cascade starts.
  Coordinate get lastPlaced =>
      _lastPlaced ?? (throw StateError('no stack was placed yet'));

  /// The offered stack placed on [at]: one move more, and the tray offers
  /// the next stack. Refuses a cell where [canPlaceAt] is false (check
  /// `sort-cell`), so a stack is never overwritten; the rules ask
  /// [canPlaceAt] first.
  SortState withStackPlaced(Coordinate at) {
    if (!canPlaceAt(at)) {
      throw InvalidValueError(
        'a stack cannot go on $at: it is off the board or holds a stack',
        'sort-cell',
      );
    }
    final draw = _source.next();
    return SortState._(
      _board.withCell(at, _offered),
      draw.piece,
      draw.rest,
      _goals,
      _moves + 1,
      _score,
      at,
      const [],
    );
  }

  /// The [board] after a cascade that [removed] those blocks, each a goal.
  SortState withCascade(Board<ColorStack> board, List<TopBlock> removed) =>
      SortState._(
        board,
        _offered,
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
      _offered,
      _source,
      _goals,
      _moves,
      _score + points,
      _lastPlaced,
      _lastRemoved,
    );
  }
}
