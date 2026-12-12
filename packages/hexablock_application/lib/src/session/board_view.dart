import 'cell_view.dart';

/// The board to draw: one view per cell (C-20, ADR-0004). The renderer is
/// the one of the board's topology, so the view carries no topology.
class BoardView {
  /// A board of [cells].
  BoardView(List<CellView> cells) : _cells = List.unmodifiable(cells);

  final List<CellView> _cells;

  /// The cells, in the topology's fixed order.
  List<CellView> get cells => _cells;
}
