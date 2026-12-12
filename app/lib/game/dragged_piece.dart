import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../rendering/board_renderer.dart';
import '../screen_keys.dart';

/// Floating piece drawn above the player's finger during a drag or return
/// animation (FR-32, FR-41).
///
/// Kept in its own widget so visual restyling (shadows, glow, tile finish) is
/// isolated from the gesture and placement mechanics of `GameScreen`.
class DraggedPiece extends StatelessWidget {
  /// Creates the floating piece overlay centered at [center] in its parent
  /// [Stack], drawn by [renderer] at its cell size.
  const DraggedPiece({
    required this.piece,
    required this.center,
    required this.renderer,
    required this.palette,
    this.symbols = false,
    super.key,
  });

  /// The piece being dragged.
  final PieceView piece;

  /// The visual center of the piece in the parent [Stack]'s coordinates.
  final Offset center;

  /// A renderer with cells as large as the board's.
  final IBoardRenderer renderer;

  /// The active theme's board palette.
  final Map<String, Color> palette;

  /// Whether color symbols are enabled (FR-18).
  final bool symbols;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(
        key: ScreenKeys.draggedPiece,
        painter: _DraggedPiecePainter(
          piece: piece,
          center: center,
          renderer: renderer,
          palette: palette,
          symbols: symbols,
        ),
      ),
    ),
  );
}

class _DraggedPiecePainter extends CustomPainter {
  const _DraggedPiecePainter({
    required this.piece,
    required this.center,
    required this.renderer,
    required this.palette,
    required this.symbols,
  });

  final PieceView piece;
  final Offset center;
  final IBoardRenderer renderer;
  final Map<String, Color> palette;
  final bool symbols;

  @override
  void paint(Canvas canvas, Size size) {
    if (piece.cells.isEmpty) {
      return;
    }
    // Subtle drop shadow underneath the floating piece so it separates from
    // the board and preview shading below.
    final shadowPalette = <String, Color>{
      ...palette,
      for (final fill in piece.fills) fill: const Color(0x44000000),
    };
    renderer
      ..paintPiece(canvas, piece, center.translate(0, 6), shadowPalette)
      ..paintPiece(canvas, piece, center, palette);
    if (symbols) {
      final boardAsPiece = BoardView([
        for (final cell in piece.cells)
          CellView(cell, piece.fills, '', const []),
      ]);
      // Compute centroid shift so symbols sit on the exact floating hex cells.
      final first = piece.cells.first;
      final shift =
          renderer.pieceCellOffset(piece, first) -
          (renderer.centreOf(first) - Offset.zero);
      renderer
          .sized(renderer.cellSize, center + shift)
          .paint(canvas, boardAsPiece, palette, true);
    }
  }

  @override
  bool shouldRepaint(_DraggedPiecePainter oldDelegate) =>
      oldDelegate.piece != piece ||
      oldDelegate.center != center ||
      oldDelegate.renderer.cellSize != renderer.cellSize ||
      oldDelegate.symbols != symbols;
}
