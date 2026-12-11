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
    this.scale = 1,
    this.lift = 1,
    this.shadow = true,
    this.symbols = false,
    super.key,
  });

  /// The piece being dragged.
  final PieceView piece;

  /// The visual center of the piece in the parent [Stack]'s coordinates.
  final Offset center;

  /// A renderer with cells as large as the board's.
  final IBoardRenderer renderer;

  /// The size of the piece against the board's (the tray's scale while it
  /// rises or returns, 1 or [IBoardRenderer.liftScale] when held).
  final double scale;

  /// How far the piece is lifted, 0 in the tray to 1 held: its shadow
  /// separates as it rises (specification §7.1).
  final double lift;

  /// Whether the piece casts its held shadow (not while it settles or goes
  /// back to the tray).
  final bool shadow;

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
          renderer: renderer.sized(renderer.cellSize * scale),
          palette: palette,
          symbols: symbols,
          scale: scale,
          lift: lift,
          shadow: shadow,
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
    required this.scale,
    required this.lift,
    required this.shadow,
  });

  final PieceView piece;
  final Offset center;
  final IBoardRenderer renderer;
  final Map<String, Color> palette;
  final bool symbols;
  final double scale;
  final double lift;
  final bool shadow;

  double _lerp(double a, double b) => a + (b - a) * lift;

  @override
  void paint(Canvas canvas, Size size) {
    if (piece.cells.isEmpty) {
      return;
    }
    if (shadow) {
      renderer.paintPieceShadow(
        canvas,
        piece,
        center.translate(_lerp(3, 10), _lerp(3, 12)),
        _lerp(.55, .4) * scale,
      );
    }
    renderer.paintPiece(canvas, piece, center, palette);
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
      oldDelegate.scale != scale ||
      oldDelegate.lift != lift ||
      oldDelegate.shadow != shadow ||
      oldDelegate.renderer.cellSize != renderer.cellSize ||
      oldDelegate.symbols != symbols;
}
