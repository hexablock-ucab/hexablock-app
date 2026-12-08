import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

/// Draws a board view and the tray pieces, and maps screen positions and
/// gestures back to cells and directions (ADR-0004, NFR-02, C-31).
///
/// One per topology: drawing varies by topology, not by variant, because
/// every variant's look comes from the neutral `CellView`.
abstract interface class IBoardRenderer {
  /// The size of a cell in logical pixels.
  double get cellSize;

  /// A renderer of the same cell shape that fits [board] inside [space].
  IBoardRenderer fitted(BoardView board, Size space);

  /// A renderer of the same cell shape with cells of [cellSize] and the cell
  /// at position zero at [origin].
  IBoardRenderer sized(double cellSize, [Offset origin = Offset.zero]);

  /// The screen point at the middle of the cell at [position].
  Offset centreOf(List<int> position);

  /// The offset from the point [paintPiece] draws [piece] at to the middle of
  /// its cell [cell].
  Offset pieceCellOffset(PieceView piece, List<int> cell);

  /// Shades [cells] where a dragged piece would land, as [valid] or not
  /// (FR-32, FR-41).
  void paintPreview(
    Canvas canvas,
    Iterable<List<int>> cells,
    bool valid,
    Map<String, Color> palette,
  );

  /// Draws [board]; [symbols] adds a symbol per color (FR-18).
  void paint(
    Canvas canvas,
    BoardView board,
    Map<String, Color> palette,
    bool symbols,
  );

  /// Draws [piece] centred on [at].
  void paintPiece(
    Canvas canvas,
    PieceView piece,
    Offset at,
    Map<String, Color> palette,
  );

  /// Whether [position] falls on a cell of [board].
  bool hitsCell(Offset position, BoardView board);

  /// The cell under [position]; only where [hitsCell].
  List<int> cellAt(Offset position, BoardView board);

  /// Whether a drag of [gesture] is long enough to be a swipe.
  bool isSwipe(Offset gesture);

  /// The direction of a swipe; only where [isSwipe].
  int directionOf(Offset gesture);
}
