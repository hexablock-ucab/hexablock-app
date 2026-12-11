import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hexablock_theme.dart';
import 'board_renderer.dart';

/// Renders a hexagonal board of pointy hexagons (ADR-0004, C-14).
///
/// A position is the axial pair `[q, r]`. Axial ⇄ pixel conversion adapted
/// from Red Blob Games, "Hexagonal Grids" (Amit Patel),
/// https://www.redblobgames.com/grids/hexagons/. Each cell draws its fills
/// as layers, bottom to top, with its label, and a symbol per color key when
/// the preference asks for it (FR-18).
class HexBoardRenderer implements IBoardRenderer {
  /// A renderer with hexagons of radius [cellSize] and the cell `[0, 0]` at
  /// [origin].
  HexBoardRenderer(double cellSize, Offset origin)
    : _cellSize = cellSize,
      _origin = origin;

  final double _cellSize;
  final Offset _origin;

  static final double _sqrt3 = math.sqrt(3);

  /// The empty cell, the cell outline and the ink of labels and symbols.
  static const String emptyKey = 'cell-empty';

  /// The outline of a cell.
  static const String lineKey = 'line';

  /// The ink of labels and symbols.
  static const String inkKey = 'ink';

  /// The border color for a valid drop preview (from `docs/ui/tokens.json`).
  static const String dropValidKey = 'drop-valid';

  /// The fill color for a valid drop preview (from `docs/ui/tokens.json`).
  static const String dropValidFillKey = 'drop-valid-fill';

  /// The border color for an invalid drop preview (from `docs/ui/tokens.json`).
  static const String dropInvalidKey = 'drop-invalid';

  /// The fill color for an invalid drop preview (from `docs/ui/tokens.json`).
  static const String dropInvalidFillKey = 'drop-invalid-fill';

  /// The radius of each hexagon in logical pixels.
  @override
  double get cellSize => _cellSize;

  @override
  HexBoardRenderer sized(double cellSize, [Offset origin = Offset.zero]) =>
      HexBoardRenderer(cellSize, origin);

  @override
  HexBoardRenderer fitted(BoardView board, Size space) {
    final unit = HexBoardRenderer(1, Offset.zero);
    var minX = double.infinity;
    var maxX = -double.infinity;
    var minY = double.infinity;
    var maxY = -double.infinity;
    for (final cell in board.cells) {
      final c = unit.centreOf(cell.position);
      minX = math.min(minX, c.dx);
      maxX = math.max(maxX, c.dx);
      minY = math.min(minY, c.dy);
      maxY = math.max(maxY, c.dy);
    }
    if (board.cells.isEmpty || space.width <= 0 || space.height <= 0) {
      return HexBoardRenderer(1, Offset.zero);
    }
    final width = maxX - minX + _sqrt3;
    final height = maxY - minY + 2.4;
    final size = math.min(space.width / width, space.height / height) * 0.95;
    final origin = Offset(
      space.width / 2 - (minX + maxX) / 2 * size,
      space.height / 2 - (minY + maxY) / 2 * size,
    );
    return HexBoardRenderer(size, origin);
  }

  /// The color key of each symbol shape (FR-18).
  static const Map<String, String> symbolOf = {
    'red': 'circle',
    'orange': 'triangle',
    'yellow': 'star',
    'green': 'square',
    'cyan': 'diamond',
    'violet': 'cross',
  };

  /// The centre of the cell [q, r] on screen.
  @override
  Offset centreOf(List<int> position) {
    final q = position[0];
    final r = position[1];
    return _origin +
        Offset(_cellSize * _sqrt3 * (q + r / 2), _cellSize * 1.5 * r);
  }

  @override
  void paint(
    Canvas canvas,
    BoardView board,
    Map<String, Color> palette,
    bool symbols,
  ) {
    final empty = palette[emptyKey] ?? const Color(0xFF121A40);
    final line = palette[lineKey] ?? const Color(0xFF34408A);
    for (final cell in board.cells) {
      final centre = centreOf(cell.position);
      if (cell.fills.isEmpty) {
        _hexagon(canvas, centre, _cellSize * 0.94, Paint()..color = empty);
        _hexagon(
          canvas,
          centre,
          _cellSize * 0.94,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        continue;
      }
      _layers(canvas, centre, cell.fills, palette, _cellSize * 0.94);
      final top = cell.fills.last;
      final ink = palette[inkKey] ?? const Color(0xFF1A1300);
      if (symbols && symbolOf.containsKey(top)) {
        _symbol(
          canvas,
          centre.translate(0, -_cellSize * 0.32),
          _cellSize * 0.2,
          symbolOf[top]!,
          ink,
        );
      }
      if (cell.label.isNotEmpty) {
        _label(
          canvas,
          centre.translate(0, symbols ? _cellSize * 0.12 : 0),
          cell.label,
          ink,
        );
      }
    }
  }

  @override
  void paintPiece(
    Canvas canvas,
    PieceView piece,
    Offset at,
    Map<String, Color> palette,
  ) {
    if (piece.cells.isEmpty) {
      return;
    }
    final centres = [for (final cell in piece.cells) centreOf(cell) - _origin];
    var middle = Offset.zero;
    for (final c in centres) {
      middle += c;
    }
    middle = middle / centres.length.toDouble();
    for (final c in centres) {
      _layers(canvas, at + c - middle, [piece.fill], palette, _cellSize * 0.94);
    }
  }

  /// Screen offset from [at] (the visual center passed to [paintPiece]) to the
  /// center of [relativeCell] within [piece].
  @override
  Offset pieceCellOffset(PieceView piece, List<int> relativeCell) {
    if (piece.cells.isEmpty) {
      return Offset.zero;
    }
    final centres = [for (final cell in piece.cells) centreOf(cell) - _origin];
    var middle = Offset.zero;
    for (final c in centres) {
      middle += c;
    }
    middle = middle / centres.length.toDouble();
    return (centreOf(relativeCell) - _origin) - middle;
  }

  /// Shades [cells] on the board to preview where a dragged piece would land,
  /// using the `drop-valid` or `drop-invalid` tokens (FR-32, FR-41, NFR-07c).
  @override
  void paintPreview(
    Canvas canvas,
    Iterable<List<int>> cells,
    bool valid,
    Map<String, Color> palette,
  ) {
    final stroke =
        palette[valid ? dropValidKey : dropInvalidKey] ??
        (valid ? const Color(0xFF3FE0E0) : const Color(0xFFFF7A5C));
    final fill =
        palette[valid ? dropValidFillKey : dropInvalidFillKey] ??
        stroke.withValues(alpha: 0.28);
    final fillPaint = Paint()..color = fill;
    final strokePaint = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    for (final cell in cells) {
      final centre = centreOf(cell);
      _hexagon(canvas, centre, _cellSize * 0.94, fillPaint);
      _hexagon(canvas, centre, _cellSize * 0.94, strokePaint);
      if (!valid) {
        final arm = _cellSize * 0.26;
        final crossPaint = Paint()
          ..color = stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(
            centre + Offset(-arm, -arm),
            centre + Offset(arm, arm),
            crossPaint,
          )
          ..drawLine(
            centre + Offset(arm, -arm),
            centre + Offset(-arm, arm),
            crossPaint,
          );
      }
    }
  }

  @override
  bool hitsCell(Offset position, BoardView board) {
    final cell = _round(position);
    return board.cells.any(
      (c) => c.position[0] == cell[0] && c.position[1] == cell[1],
    );
  }

  @override
  List<int> cellAt(Offset position, BoardView board) => _round(position);

  @override
  bool isSwipe(Offset gesture) => gesture.distance >= _cellSize * 0.6;

  @override
  int directionOf(Offset gesture) {
    final degrees = math.atan2(-gesture.dy, gesture.dx) * 180 / math.pi;
    return ((degrees / 60).round() % 6 + 6) % 6;
  }

  List<int> _round(Offset position) {
    final p = position - _origin;
    final q = (_sqrt3 / 3 * p.dx - p.dy / 3) / _cellSize;
    final r = (2 / 3 * p.dy) / _cellSize;
    final s = -q - r;
    var rq = q.round();
    var rr = r.round();
    final rs = s.round();
    final dq = (rq - q).abs();
    final dr = (rr - r).abs();
    final ds = (rs - s).abs();
    if (dq > dr && dq > ds) {
      rq = -rr - rs;
    } else if (dr > ds) {
      rr = -rq - rs;
    }
    return [rq, rr];
  }

  void _layers(
    Canvas canvas,
    Offset centre,
    List<String> fills,
    Map<String, Color> palette,
    double size,
  ) {
    final step = size * 0.1;
    final shown = fills.length > 4 ? fills.sublist(fills.length - 4) : fills;
    for (var i = 0; i < shown.length; i++) {
      final depth = shown.length - 1 - i;
      final color = palette[shown[i]] ?? const Color(0xFF888888);
      final at = centre.translate(0, depth * step);
      _hexagon(canvas, at, size, Paint()..color = _darker(color, depth));
    }
    _hexagon(
      canvas,
      centre,
      size,
      Paint()
        ..color = const Color(0x59FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  static Color _darker(Color color, int depth) => depth == 0
      ? color
      : Color.lerp(color, const Color(0xFF000000), 0.12 * depth)!;

  static void _hexagon(Canvas canvas, Offset centre, double size, Paint paint) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = math.pi / 180 * (60 * i - 30);
      final point =
          centre + Offset(size * math.cos(angle), size * math.sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _label(Canvas canvas, Offset centre, String text, Color ink) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: ink,
          fontFamily: HexaBlockTheme.fontFamily,
          fontSize: _cellSize * 0.55,
          fontWeight: FontWeight.w600,
          fontFeatures: HexaBlockTheme.tabularFigures,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      centre - Offset(painter.width / 2, painter.height / 2),
    );
  }

  static void _symbol(
    Canvas canvas,
    Offset centre,
    double size,
    String shape,
    Color ink,
  ) {
    final paint = Paint()..color = ink;
    switch (shape) {
      case 'circle':
        canvas.drawCircle(centre, size, paint);
      case 'square':
        canvas.drawRect(
          Rect.fromCenter(
            center: centre,
            width: size * 1.7,
            height: size * 1.7,
          ),
          paint,
        );
      case 'diamond':
        canvas.drawPath(
          Path()
            ..moveTo(centre.dx, centre.dy - size * 1.2)
            ..lineTo(centre.dx + size * 1.2, centre.dy)
            ..lineTo(centre.dx, centre.dy + size * 1.2)
            ..lineTo(centre.dx - size * 1.2, centre.dy)
            ..close(),
          paint,
        );
      case 'triangle':
        canvas.drawPath(
          Path()
            ..moveTo(centre.dx, centre.dy - size * 1.1)
            ..lineTo(centre.dx + size * 1.1, centre.dy + size * 0.9)
            ..lineTo(centre.dx - size * 1.1, centre.dy + size * 0.9)
            ..close(),
          paint,
        );
      case 'cross':
        final bar = size * 0.45;
        canvas
          ..drawRect(
            Rect.fromCenter(center: centre, width: size * 2, height: bar * 2),
            paint,
          )
          ..drawRect(
            Rect.fromCenter(center: centre, width: bar * 2, height: size * 2),
            paint,
          );
      default:
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? size * 1.2 : size * 0.5;
          final angle = math.pi / 5 * i - math.pi / 2;
          final point =
              centre +
              Offset(radius * math.cos(angle), radius * math.sin(angle));
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(path..close(), paint);
    }
  }
}
