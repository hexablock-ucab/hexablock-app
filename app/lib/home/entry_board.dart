import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../rendering/board_palette.dart';
import '../rendering/board_renderer.dart';
import '../theme/onix_motion.dart';

/// The sample board of a game's entry (spec §6.7): its tiles come in from the
/// middle outwards, 60 ms per step; with reduced motion they are just there.
class EntryBoard extends StatefulWidget {
  /// The sample [board] drawn with [renderer].
  const EntryBoard({required this.board, required this.renderer, super.key});

  /// The cells and their tiles.
  final BoardView board;

  /// Draws them.
  final IBoardRenderer renderer;

  @override
  State<EntryBoard> createState() => _EntryBoardState();
}

class _EntryBoardState extends State<EntryBoard>
    with SingleTickerProviderStateMixin {
  late final int _steps = widget.board.cells.fold(
    0,
    (most, cell) => math.max(most, _distance(cell.position)),
  );
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: OnixMotion.tileIn + OnixMotion.entryStep * _steps,
  );

  // The number of steps from the middle of an axial position.
  static int _distance(List<int> at) =>
      math.max(at[0].abs(), math.max(at[1].abs(), (at[0] + at[1]).abs()));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (_entrance.isDismissed) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.infinite,
      painter: _EntryBoardPainter(
        widget.board,
        widget.renderer,
        BoardPalette.of(context),
        _entrance,
      ),
    ),
  );
}

class _EntryBoardPainter extends CustomPainter {
  _EntryBoardPainter(this.board, this.renderer, this.palette, this.entrance)
    : super(repaint: entrance);

  final BoardView board;
  final IBoardRenderer renderer;
  final Map<String, Color> palette;
  final AnimationController entrance;

  @override
  void paint(Canvas canvas, Size size) {
    final space = Size(size.width - 32, size.height - 24);
    if (space.width <= 0 || space.height <= 0) {
      return;
    }
    final fitted = renderer.fitted(board, space);
    canvas
      ..save()
      ..translate(16, 12);
    fitted.paintPlate(canvas, board, palette);
    final total = entrance.duration!.inMicroseconds;
    final now = entrance.value * total;
    for (final cell in board.cells) {
      if (cell.fills.isEmpty) {
        continue;
      }
      final start =
          OnixMotion.entryStep.inMicroseconds *
          _EntryBoardState._distance(cell.position);
      final t = ((now - start) / OnixMotion.tileIn.inMicroseconds).clamp(
        0.0,
        1.0,
      );
      if (t <= 0) {
        continue;
      }
      fitted.paintLooseTile(
        canvas,
        // A numbered tile is drawn from its number, a plain one from its
        // color.
        cell.label.isEmpty ? cell.fills.last : cell.label,
        palette,
        fitted.centreOf(cell.position),
        scale: OnixMotion.easeOutBack.transform(t),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EntryBoardPainter old) =>
      old.board != board || old.palette != palette;
}
