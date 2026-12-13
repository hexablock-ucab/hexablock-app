import 'package:material_ui/material_ui.dart';

import '../rendering/onix/board_plate_painter.dart';
import '../rendering/onix/hex_geometry.dart';
import '../rendering/onix/line_tile_painter.dart';
import '../rendering/onix/onix_paint.dart';
import '../theme/hexablock_theme.dart';

/// Six flat tiles, one per color, that show what «Symbols on tiles» changes
/// (spec §14.2).
class SymbolSample extends StatelessWidget {
  /// The sample, with the symbols when [symbols].
  const SymbolSample({required this.symbols, super.key});

  /// Whether the symbols show.
  final bool symbols;

  static const List<String> _keys = [
    'red',
    'orange',
    'yellow',
    'green',
    'cyan',
    'violet',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 342 / 70,
        child: CustomPaint(
          painter: _SamplePainter(
            [for (final key in _keys) colors.color('tile-$key')],
            (
              plate: colors.color('plate'),
              sideLeft: colors.color('plate-side-left'),
              sideRight: colors.color('plate-side-right'),
              well: colors.color('cell-empty'),
            ),
            symbols: symbols,
          ),
        ),
      ),
    );
  }
}

class _SamplePainter extends CustomPainter {
  _SamplePainter(this.tiles, this.plate, {required this.symbols});

  final List<Color> tiles;
  final PlateColors plate;
  final bool symbols;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 342);
    const radius = 29.5;
    const squash = HexGeometry.boardSquash;
    final centres = [
      for (var i = 0; i < tiles.length; i++)
        Offset(171 + (i - 2.5) * radius * 1.732, 32),
    ];
    BoardPlatePainter(plate).paint(canvas, centres, radius, squash);
    for (final (i, color) in tiles.indexed) {
      const painter = LineTilePainter(radius * .88);
      painter.paint(
        canvas,
        centres[i],
        color,
        symbol: symbols ? OnixSymbol.values[i] : null,
      );
    }
  }

  @override
  bool shouldRepaint(_SamplePainter old) => old.symbols != symbols;
}
