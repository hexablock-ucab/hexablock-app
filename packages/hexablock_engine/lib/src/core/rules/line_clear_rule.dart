import '../board/board.dart';
import '../geometry/coordinate.dart';

/// The board after the full rows were emptied, the rows, and the emptied
/// cells; a cell on two full rows is in [cleared] once (FR-33, LINES-1,
/// LINES-2).
typedef ClearedRows<TCell> = ({
  Board<TCell> board,
  List<List<Coordinate>> lines,
  Set<Coordinate> cleared,
});

/// What a placement clears, as the rules of a variant see it (GoF Strategy;
/// NFR-01, NFR-04): another way of clearing is one new class.
abstract interface class ILineClearRule<TCell> {
  /// The full rows of [board] and the board with them emptied.
  ClearedRows<TCell> clearFullRows(Board<TCell> board);

  /// The rows of [board] that would be cleared by occupying [placed], among
  /// those the placement takes part in; nothing changes.
  List<List<Coordinate>> rowsFilledBy(
    Board<TCell> board,
    Set<Coordinate> placed,
  );
}

/// Finds the full rows of a board along every axis of its topology and
/// empties them in one step (GoF Strategy; NFR-04, FR-33, LINES-1, LINES-2).
///
/// Clearing every line at once makes the result independent of the order in
/// which the lines are found. [TCell] has no bound: the rule only asks
/// whether a cell is empty.
class LineClearRule<TCell> implements ILineClearRule<TCell> {
  /// Creates the rule.
  LineClearRule();

  @override
  ClearedRows<TCell> clearFullRows(Board<TCell> board) {
    final lines = [
      for (final row in board.rows)
        if (!row.any(board.isEmptyAt)) row,
    ];
    final cleared = {for (final line in lines) ...line};
    return (
      board: board.withoutCells(cleared),
      lines: List.unmodifiable(lines),
      cleared: Set.unmodifiable(cleared),
    );
  }

  @override
  List<List<Coordinate>> rowsFilledBy(
    Board<TCell> board,
    Set<Coordinate> placed,
  ) => [
    for (final row in board.rows)
      if (row.any(placed.contains) &&
          row.every((at) => placed.contains(at) || !board.isEmptyAt(at)))
        row,
  ];
}
