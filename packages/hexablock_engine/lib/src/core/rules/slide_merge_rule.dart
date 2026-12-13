import '../board/board.dart';
import '../geometry/coordinate.dart';
import 'mergeable.dart';

/// The board after the collisions of a slide merged, each merged content
/// keyed by the cell where it lies (FR-62, MERGE-2), and the cell each
/// content of the board before went to.
typedef MergedBoard<TCell> = ({
  Board<TCell> board,
  Map<Coordinate, TCell> merged,
  Map<Coordinate, Coordinate> moves,
});

/// What a swipe does to a board, as the rules of a variant see it (GoF
/// Strategy; NFR-01, NFR-04): another way of merging is one new class.
abstract interface class ISlideMergeRule<TCell extends IMergeable<TCell>> {
  /// The whole swipe [towards] a direction, with the cell each content of
  /// [board] went to.
  MergedBoard<TCell> slide(Board<TCell> board, int towards);

  /// Whether a swipe in direction [towards] would move or merge anything.
  bool changes(Board<TCell> board, int towards);

  /// Whether a swipe in some direction would change [board] (MERGE-1).
  bool canSlide(Board<TCell> board);
}

/// The merge-on-collision rule of assignment §1.5, reusable by any variant
/// whose cells merge (GoF Strategy; C-19f, NFR-04, FR-61, FR-62, FR-64,
/// MERGE-1, MERGE-2).
///
/// The bound on [TCell] is the capability the rule needs: a content that
/// knows whether and how it merges, so the rule never names a variant.
class SlideMergeRule<TCell extends IMergeable<TCell>>
    implements ISlideMergeRule<TCell> {
  /// Creates the rule.
  SlideMergeRule();

  /// [board] with every content moved as far as it can towards the edge in
  /// direction [towards], without merging.
  Board<TCell> compact(Board<TCell> board, int towards) =>
      _slid(board, towards).board;

  /// [board] after each content merged into its neighbor towards the edge,
  /// then compacted again (MERGE-2).
  ///
  /// The cells nearest the edge go first, and a merged content does not
  /// merge again in the same move, so three equal contents in a row give one
  /// merge against the edge and the result never depends on the scan order.
  MergedBoard<TCell> mergeCollisions(Board<TCell> board, int towards) {
    final contents = Map.of(board.occupied);
    final products = <Coordinate>{};
    final into = <Coordinate, Coordinate>{};
    for (final cell in board.orderedTowards(towards)) {
      final moving = contents[cell];
      if (moving == null ||
          products.contains(cell) ||
          !board.hasNeighborTowards(cell, towards)) {
        continue;
      }
      final next = board.neighborTowards(cell, towards);
      final standing = contents[next];
      if (standing == null ||
          products.contains(next) ||
          !moving.canMergeWith(standing)) {
        continue;
      }
      contents[next] = moving.mergedWith(standing);
      contents.remove(cell);
      products.add(next);
      into[cell] = next;
    }
    final slid = _slid(
      board.withoutCells(board.occupied.keys).withCells(contents),
      towards,
    );
    return (
      board: slid.board,
      merged: Map.unmodifiable(<Coordinate, TCell>{
        for (final product in products)
          slid.moves[product]!: slid.board.cellAt(slid.moves[product]!),
      }),
      moves: Map.unmodifiable(<Coordinate, Coordinate>{
        for (final cell in board.occupied.keys)
          cell: slid.moves[into[cell] ?? cell]!,
      }),
    );
  }

  /// The whole swipe [towards] a direction: compact, merge the collisions
  /// and compact again, with the cell each content of [board] went to.
  @override
  MergedBoard<TCell> slide(Board<TCell> board, int towards) {
    final compacted = _slid(board, towards);
    final merged = mergeCollisions(compacted.board, towards);
    return (
      board: merged.board,
      merged: merged.merged,
      moves: Map.unmodifiable(<Coordinate, Coordinate>{
        for (final MapEntry(key: from, value: at) in compacted.moves.entries)
          from: merged.moves[at]!,
      }),
    );
  }

  /// Whether a swipe in direction [towards] would move or merge anything.
  @override
  bool changes(Board<TCell> board, int towards) {
    for (final MapEntry(key: cell, value: content) in board.occupied.entries) {
      if (!board.hasNeighborTowards(cell, towards)) {
        continue;
      }
      final next = board.neighborTowards(cell, towards);
      if (board.isEmptyAt(next) || content.canMergeWith(board.cellAt(next))) {
        return true;
      }
    }
    return false;
  }

  /// Whether a swipe in some direction would change [board] (MERGE-1).
  @override
  bool canSlide(Board<TCell> board) {
    for (var towards = 0; towards < board.directionCount; towards++) {
      if (changes(board, towards)) {
        return true;
      }
    }
    return false;
  }

  // Moves each content, nearest the edge first, while the next cell towards
  // the edge is free; the cells ahead already moved, so it never jumps over
  // a content. It answers where each content went.
  ({Board<TCell> board, Map<Coordinate, Coordinate> moves}) _slid(
    Board<TCell> board,
    int towards,
  ) {
    final placed = <Coordinate, TCell>{};
    final moves = <Coordinate, Coordinate>{};
    for (final cell in board.orderedTowards(towards)) {
      if (board.isEmptyAt(cell)) {
        continue;
      }
      var target = cell;
      while (board.hasNeighborTowards(target, towards) &&
          !placed.containsKey(board.neighborTowards(target, towards))) {
        target = board.neighborTowards(target, towards);
      }
      placed[target] = board.cellAt(cell);
      moves[cell] = target;
    }
    return (
      board: board.withoutCells(board.occupied.keys).withCells(placed),
      moves: moves,
    );
  }
}
