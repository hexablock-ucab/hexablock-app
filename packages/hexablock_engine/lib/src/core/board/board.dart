import '../errors/invalid_value_error.dart';
import '../geometry/coordinate.dart';
import '../geometry/topology.dart';

part 'board_builder.dart';

/// The immutable board: the coordinates of one topology and the content of
/// the occupied ones (C-19, C-19a, ADR-0004, NFR-04).
///
/// Every change returns a new board. As the Strategy context of [ITopology]
/// it answers the geometry the rules need, so no rule holds the topology.
/// [TCell] has no bound: the board only stores and returns contents.
/// Only [BoardBuilder] and the `with…` operations create boards, so every
/// board keeps its invariant.
class Board<TCell> {
  /// Checks the invariant: at least one coordinate (check `board-empty`),
  /// every coordinate valid in [topology] (check `board-cell`), contents only
  /// on board coordinates (check `board-content`).
  Board._(
    ITopology topology,
    List<Coordinate> coordinates,
    Map<Coordinate, TCell> contents,
  ) : _topology = topology,
      _cells = Set.unmodifiable(coordinates) {
    if (_cells.isEmpty) {
      throw InvalidValueError('a board needs at least one cell', 'board-empty');
    }
    for (final at in _cells) {
      if (!topology.isValid(at)) {
        throw InvalidValueError(
          '$at is not valid in "${topology.id}"',
          'board-cell',
        );
      }
    }
    for (final at in contents.keys) {
      if (!_cells.contains(at)) {
        throw InvalidValueError('$at is not on the board', 'board-content');
      }
    }
    _coordinates = List.unmodifiable(topology.inFixedOrder(_cells));
    _contents = Map.unmodifiable(<Coordinate, TCell>{
      for (final at in _coordinates)
        if (contents.containsKey(at)) at: contents[at] as TCell,
    });
  }

  final ITopology _topology;
  final Set<Coordinate> _cells;
  late final List<Coordinate> _coordinates;
  late final Map<Coordinate, TCell> _contents;

  /// Every coordinate of the board, in the fixed order of its topology.
  List<Coordinate> get coordinates => _coordinates;

  /// Whether [at] is a coordinate of the board.
  bool contains(Coordinate at) => _cells.contains(at);

  /// The content of [at]; only for an occupied cell (ask [isEmptyAt] first).
  TCell cellAt(Coordinate at) {
    if (!_contents.containsKey(at)) {
      throw StateError('$at holds no content');
    }
    return _contents[at] as TCell;
  }

  /// Whether [at] is on the board and holds no content.
  bool isEmptyAt(Coordinate at) => contains(at) && !_contents.containsKey(at);

  /// Whether every cell holds a content.
  bool get isFull => _contents.length == _coordinates.length;

  /// The cells without content, in the fixed order.
  List<Coordinate> get emptyCoordinates =>
      List.unmodifiable(_coordinates.where(isEmptyAt));

  /// The occupied cells and their contents, in the fixed order.
  Map<Coordinate, TCell> get occupied => _contents;

  /// The neighbors of [at] that lie on the board.
  List<Coordinate> neighborsOf(Coordinate at) =>
      List.unmodifiable(_topology.neighborsOf(at).where(contains));

  /// The neighbor of [from] in direction [towards]; only where
  /// [hasNeighborTowards].
  Coordinate neighborTowards(Coordinate from, int towards) {
    if (!hasNeighborTowards(from, towards)) {
      throw StateError('$from has no neighbor on the board towards $towards');
    }
    return _topology.step(from, towards);
  }

  /// Whether the neighbor of [from] in direction [towards] is on the board.
  bool hasNeighborTowards(Coordinate from, int towards) =>
      contains(_topology.step(from, towards));

  /// The straight rows of the board along every axis of its topology, axis
  /// by axis (LINES-1).
  List<List<Coordinate>> get rows => List.unmodifiable([
    for (var axis = 0; axis < _topology.axisCount; axis++)
      for (final row in _topology.rowsAlong(axis, _cells))
        List<Coordinate>.unmodifiable(row),
  ]);

  /// The number of directions of the topology.
  int get directionCount => _topology.directionCount;

  /// The board's cells, nearest the edge in direction [towards] first.
  List<Coordinate> orderedTowards(int towards) =>
      List.unmodifiable(_topology.orderedTowards(towards, _coordinates));

  /// [cells] in the fixed order of the topology.
  List<Coordinate> inFixedOrder(Iterable<Coordinate> cells) =>
      List.unmodifiable(_topology.inFixedOrder(cells));

  /// Whether every cell of [cells] is on the board and empty.
  bool canPlace(Set<Coordinate> cells) => cells.every(isEmptyAt);

  /// A board with [cell] on [at] (check `board-content` off the board).
  Board<TCell> withCell(Coordinate at, TCell cell) => withCells({at: cell});

  /// A board with every content of [cells] placed (check `board-content`
  /// off the board).
  Board<TCell> withCells(Map<Coordinate, TCell> cells) =>
      Board._(_topology, _coordinates, {..._contents, ...cells});

  /// A board where [cells] hold no content; a cell off the board has
  /// nothing to remove.
  Board<TCell> withoutCells(Iterable<Coordinate> cells) {
    final contents = Map.of(_contents);
    cells.forEach(contents.remove);
    return Board._(_topology, _coordinates, contents);
  }
}
