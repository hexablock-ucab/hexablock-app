import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import 'board_palette.dart';
import 'board_renderer.dart';

/// A small board with tiles, drawn by the game's own renderer, in the
/// prototype's 280 × 230 frame of at most 260 high.
class BoardThumbnail extends StatelessWidget {
  /// The thumbnail of [board] drawn with [renderer].
  const BoardThumbnail({
    required this.board,
    required this.renderer,
    super.key,
  });

  /// The cells and their tiles.
  final BoardView board;

  /// Draws them.
  final IBoardRenderer renderer;

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / 280,
          math.min(constraints.maxHeight, 260) / 230,
        );
        return Center(
          child: ExcludeSemantics(
            child: CustomPaint(
              size: Size(280 * scale, 230 * scale),
              painter: _ThumbnailPainter(board, renderer, palette),
            ),
          ),
        );
      },
    );
  }
}

class _ThumbnailPainter extends CustomPainter {
  _ThumbnailPainter(this.board, this.renderer, this.palette);

  final BoardView board;
  final IBoardRenderer renderer;
  final Map<String, Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    // The prototype's boards take about 85 % of the frame.
    final space = size * .85;
    canvas
      ..save()
      ..translate(
        (size.width - space.width) / 2,
        (size.height - space.height) / 2,
      );
    renderer.fitted(board, space).paint(canvas, board, palette, false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbnailPainter old) =>
      old.board != board || old.palette != palette;
}
