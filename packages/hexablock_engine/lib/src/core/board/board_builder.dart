part of 'board.dart';

/// Builds a valid [Board] step by step (GoF Builder; ADR-0006, NFR-01,
/// NFR-05).
///
/// A regular board of a radius (configuration) or an arbitrary set of cells
/// (a Fit figure), then the initial contents. [build] checks the invariant:
/// a negative radius gives no cell (check `board-empty`), a cell not valid in
/// the topology (check `board-cell`), a content off the board (check
/// `board-content`).
class BoardBuilder<TCell> {
  /// Starts a builder for boards of [topology].
  BoardBuilder(ITopology topology) : _topology = topology;

  final ITopology _topology;
  final Set<Coordinate> _cells = {};
  final Map<Coordinate, TCell> _contents = {};

  /// Sets the cells to the topology's regular shape of [radius].
  BoardBuilder<TCell> regular(int radius) =>
      cells(_topology.regularShape(radius));

  /// Sets the cells to [cells].
  BoardBuilder<TCell> cells(Iterable<Coordinate> cells) {
    _cells
      ..clear()
      ..addAll(cells);
    return this;
  }

  /// Puts [cell] on [at].
  BoardBuilder<TCell> withCell(Coordinate at, TCell cell) {
    _contents[at] = cell;
    return this;
  }

  /// The board, once its invariant holds.
  Board<TCell> build() => Board._(_topology, _cells.toList(), _contents);
}
