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

  /// The largest cell the look is drawn at, however wide the screen.
  double get largestCell;

  /// A renderer of the same cell shape that fits [board] inside [space].
  IBoardRenderer fitted(BoardView board, Size space);

  /// A renderer of the same cell shape with cells of [cellSize] and the cell
  /// at position zero at [origin].
  IBoardRenderer sized(double cellSize, [Offset origin = Offset.zero]);

  /// The box around [cells], from the outer corners of their cells.
  Rect boundsOf(Iterable<List<int>> cells);

  /// The screen point at the middle of the cell at [position].
  Offset centreOf(List<int> position);

  /// The offset from the point [paintPiece] draws [piece] at to the middle of
  /// its cell [cell].
  Offset pieceCellOffset(PieceView piece, List<int> cell);

  /// How much larger than a board cell a lifted piece is drawn (1.04 for a
  /// Sort stack, 1 otherwise; specification §4.2 `liftScale`).
  double get liftScale;

  /// How far above the finger a lifted piece's centre sits: `liftY`, plus
  /// one cell where the pieces are flat tiles (specification §7.1).
  double get liftRise;

  /// Marks [cells] where a dragged piece would land, [opacity] faded in
  /// (FR-32, FR-41, specification §7.1): when [valid], the G3 silhouette in
  /// the piece's [fill]; otherwise the dashed «does not fit» outline, with a
  /// cross on each of the [blocked] cells.
  void paintPreview(
    Canvas canvas,
    Iterable<List<int>> cells,
    bool valid,
    Map<String, Color> palette, {
    String fill = '',
    Iterable<List<int>> blocked = const [],
    double opacity = 1,
  });

  /// Draws the blurred shadow of [piece] centred on [at], [opacity] strong.
  void paintPieceShadow(
    Canvas canvas,
    PieceView piece,
    Offset at,
    double opacity,
  );

  /// Draws the dashed outline a lifted [piece] leaves in its tray slot,
  /// centred on [at].
  void paintSlotOutline(Canvas canvas, PieceView piece, Offset at);

  /// Draws the sheen of a snapped Fit piece over its [cells] (spec §7.4):
  /// a band of [tint]'s highlight, 55 % at its middle, crossing the piece
  /// diagonally as [progress] goes from 0 to 1, clipped to its tiles.
  void paintSheen(
    Canvas canvas,
    List<List<int>> cells,
    Color tint,
    double progress,
  );

  /// Whether a cell holds a stack of tiles (Sort) rather than one tile.
  bool get stacks;

  /// The centre of the tile at [level] (0 is the bottom) of the stack on
  /// the cell at [position]; the cell's centre when the look has no stacks.
  Offset stackTileCentre(List<int> position, int level);

  /// Draws one [fill] tile apart from its stack, centred on [at], for the
  /// cascade of Sort (spec §7.2): squashed to [flip] along [angle] while it
  /// flies, lit toward its lighter tone by [light], shrunk to [scale] and
  /// faded to [opacity]; for Lines, a seating or clearing tile (§7.3), with
  /// the symbol of its color when [symbols] (§14.2).
  void paintLooseTile(
    Canvas canvas,
    String fill,
    Map<String, Color> palette,
    Offset at, {
    double light = 0,
    double scale = 1,
    double opacity = 1,
    double flip = 1,
    double angle = 0,
    double across = 1,
    String oldLabel = '',
    double labelScale = 1,
    double labelOpacity = 1,
    bool symbols = false,
  });

  /// Draws the plate of [board] with its empty cells, which never moves
  /// (spec §6.4).
  void paintPlate(Canvas canvas, BoardView board, Map<String, Color> palette);

  /// Draws what the cells of [board] hold, over [paintPlate]; [symbols] adds
  /// a symbol per color (FR-18). It goes from the back to the front and calls
  /// [over] after each cell, to draw what belongs at its depth.
  void paintCells(
    Canvas canvas,
    BoardView board,
    Map<String, Color> palette,
    bool symbols, {
    void Function(List<int> position)? over,
  });

  /// Draws what [cell] holds in graphite, as a lost game shows it (spec
  /// §7.6), [amount] 0 to 1 over what is there.
  void paintSpentCell(Canvas canvas, CellView cell, double amount);

  /// The same for the [piece] left in the tray, centred on [at].
  void paintSpentPiece(
    Canvas canvas,
    PieceView piece,
    Offset at,
    double amount,
  );

  /// The outline of the plate under the cells of [board].
  Path plateOutline(BoardView board);

  /// Draws the well of an empty tray slot at [at], where the cells hold
  /// stacks; nothing otherwise.
  void paintTrayWell(Canvas canvas, Offset at, Map<String, Color> palette);

  /// Frames the row of cells from [first] to [last], which a drop would
  /// fill, [opacity] faded in (spec §7.1).
  void paintRowFrame(
    Canvas canvas,
    List<int> first,
    List<int> last,
    double opacity,
  );

  /// Draws the ring that widens around the cell at [position] after a great
  /// merge, [progress] 0 to 1 of its way (spec §7.5).
  void paintRing(Canvas canvas, List<int> position, double progress);

  /// Draws [board], its plate and its cells; [symbols] adds a symbol per
  /// color (FR-18).
  void paint(
    Canvas canvas,
    BoardView board,
    Map<String, Color> palette,
    bool symbols,
  );

  /// Draws [piece] centred on [at]; [symbols] adds the symbol of its color
  /// (FR-18).
  void paintPiece(
    Canvas canvas,
    PieceView piece,
    Offset at,
    Map<String, Color> palette, {
    bool symbols = false,
  });

  /// Whether [position] falls on a cell of [board].
  bool hitsCell(Offset position, BoardView board);

  /// The cell under [position]; only where [hitsCell].
  List<int> cellAt(Offset position, BoardView board);

  /// Whether a drag of [gesture] is long enough to be a swipe.
  bool isSwipe(Offset gesture);

  /// The direction of a swipe; only where [isSwipe].
  int directionOf(Offset gesture);
}
