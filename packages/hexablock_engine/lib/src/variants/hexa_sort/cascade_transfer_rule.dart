import '../../core/board/board.dart';
import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';
import 'color_stack.dart';
import 'sort_events.dart';
import 'top_block.dart';

/// The board after a cascade, the blocks it removed and its events in order.
typedef Cascade = ({
  Board<ColorStack> board,
  List<TopBlock> removed,
  List<GameEvent> events,
});

/// What a placed stack sets off (GoF Strategy; NFR-01): another way of
/// resolving a placement is one new class.
abstract interface class ICascadeRule {
  /// Runs the cascade after a stack was placed at [placedAt].
  Cascade resolveFrom(Board<ColorStack> board, Coordinate placedAt);
}

/// The resolution rule of Hexa Sort (§1.5 "cascade transfer"; FR-52, FR-53,
/// SORT-1 to SORT-4).
///
/// Top blocks of the same color move toward the neighbor with the larger top
/// block (a tie goes to the stack changed last, else to the lower cell), in
/// the order of SORT-3, until nothing moves. A top block of 10 or more tiles
/// is removed at once (SORT-4).
class CascadeTransferRule implements ICascadeRule {
  /// The rule; it holds no state.
  const CascadeTransferRule();

  @override
  Cascade resolveFrom(Board<ColorStack> board, Coordinate placedAt) {
    final order = {for (final (i, at) in board.coordinates.indexed) at: i};
    final removed = <TopBlock>[];
    final events = <GameEvent>[];
    var current = board;
    var recent = placedAt;

    // SORT-4 also applies to a stack that arrives holding a block of 10.
    current = _removeIfFull(current, recent, removed, events);

    while (true) {
      final pair = _nextPair(current, recent, order);
      if (pair == null) {
        break;
      }
      final (a, b) = pair;
      final sizeA = current.cellAt(a).topBlock.size;
      final sizeB = current.cellAt(b).topBlock.size;
      final Coordinate to;
      if (sizeA != sizeB) {
        to = sizeA > sizeB ? a : b;
      } else if (a == recent || b == recent) {
        to = recent;
      } else {
        to = order[a]! < order[b]! ? a : b;
      }
      final from = to == a ? b : a;
      final tiles = current.cellAt(from).topBlock.size;
      current = _transfer(current, from, to);
      events.add(StackTransferred(from, to, tiles));
      recent = to;
      current = _removeIfFull(current, recent, removed, events);
    }
    return (
      board: current,
      removed: List.unmodifiable(removed),
      events: List.unmodifiable(events),
    );
  }

  /// The eligible pair SORT-3 runs next, or null when nothing can move.
  static (Coordinate, Coordinate)? _nextPair(
    Board<ColorStack> board,
    Coordinate recent,
    Map<Coordinate, int> order,
  ) {
    (Coordinate, Coordinate)? best;
    (int, int)? bestKey;
    var bestTouchesRecent = false;
    for (final at in board.coordinates) {
      if (board.isEmptyAt(at)) {
        continue;
      }
      final color = board.cellAt(at).topBlock.color;
      for (final other in board.neighborsOf(at)) {
        if (order[other]! <= order[at]! || board.isEmptyAt(other)) {
          continue;
        }
        if (board.cellAt(other).topBlock.color != color) {
          continue;
        }
        final touches = at == recent || other == recent;
        final (int, int) key;
        if (touches) {
          final rest = at == recent ? other : at;
          // The smallest blocks first: they gather on the changed stack
          // before it moves on.
          key = (board.cellAt(rest).topBlock.size, order[rest]!);
        } else {
          key = (order[at]!, order[other]!);
        }
        final better =
            best == null ||
            (touches && !bestTouchesRecent) ||
            (touches == bestTouchesRecent && _isBefore(key, bestKey!));
        if (better) {
          best = (at, other);
          bestKey = key;
          bestTouchesRecent = touches;
        }
      }
    }
    return best;
  }

  static bool _isBefore((int, int) a, (int, int) b) =>
      a.$1 < b.$1 || (a.$1 == b.$1 && a.$2 < b.$2);

  static Board<ColorStack> _transfer(
    Board<ColorStack> board,
    Coordinate from,
    Coordinate to,
  ) {
    final source = board.cellAt(from);
    final moved = board.withCell(
      to,
      board.cellAt(to).withBlockOnTop(source.topBlock),
    );
    return source.isSingleBlock
        ? moved.withoutCells([from])
        : moved.withCell(from, source.withoutTopBlock());
  }

  static Board<ColorStack> _removeIfFull(
    Board<ColorStack> board,
    Coordinate at,
    List<TopBlock> removed,
    List<GameEvent> events,
  ) {
    if (board.isEmptyAt(at)) {
      return board;
    }
    final stack = board.cellAt(at);
    final block = stack.topBlock;
    if (!block.reachesRemoval) {
      return board;
    }
    removed.add(block);
    events.add(BlockRemoved(at, block.size));
    return stack.isSingleBlock
        ? board.withoutCells([at])
        : board.withCell(at, stack.withoutTopBlock());
  }
}
