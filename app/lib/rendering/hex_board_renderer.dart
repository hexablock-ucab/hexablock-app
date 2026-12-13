import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/onix_motion.dart';
import 'board_palette.dart';
import 'board_renderer.dart';
import 'onix/board_plate_painter.dart';
import 'onix/drag_marks_painter.dart';
import 'onix/hex_geometry.dart';
import 'onix/onix_colors.dart';
import 'onix/tile_look.dart';
import 'onix/tile_sprite_cache.dart';

/// Renders a hexagonal board of pointy hexagons (ADR-0004, C-14) in the
/// Ónix look (specification §5): a raised plate with a well per cell, seen
/// by a camera that squashes the height, and the tiles of the game's
/// [ITileLook], each painted once into a [TileSpriteCache].
///
/// A position is the axial pair `[q, r]`. Axial ⇄ pixel conversion adapted
/// from Red Blob Games, "Hexagonal Grids" (Amit Patel),
/// https://www.redblobgames.com/grids/hexagons/.
class HexBoardRenderer implements IBoardRenderer {
  /// A renderer with hexagons of radius [cellSize] and the cell `[0, 0]` at
  /// [origin], drawing tiles with [look] (Lines tiles by default) into
  /// [sprites].
  HexBoardRenderer(
    double cellSize,
    Offset origin, {
    this._look = const OutlineTileLook(.88, largestCell: 26),
    TileSpriteCache? sprites,
  }) : _cellSize = cellSize,
       _origin = origin,
       _sprites = sprites ?? TileSpriteCache();

  final double _cellSize;
  final Offset _origin;
  final ITileLook _look;
  final TileSpriteCache _sprites;

  /// The empty cell, the cell outline and the ink of labels and symbols.
  static const String emptyKey = 'cell-empty';

  /// The outline of a cell.
  static const String lineKey = 'line';

  /// The ink of labels and symbols.
  static const String inkKey = 'ink';

  /// The face of the board plate.
  static const String plateKey = 'plate';

  /// The left side of the board plate.
  static const String plateSideLeftKey = 'plate-side-left';

  /// The right side of the board plate.
  static const String plateSideRightKey = 'plate-side-right';

  /// The well of a Sort cell and the fill of the tray.
  static const String wellKey = 'well';

  /// The well of a Sort tray slot.
  static const String wellStrongKey = 'well-strong';

  /// The border color for a valid drop preview (from `docs/ui/tokens.json`).
  static const String dropValidKey = 'drop-valid';

  /// The fill color for a valid drop preview (from `docs/ui/tokens.json`).
  static const String dropValidFillKey = 'drop-valid-fill';

  /// The border color for an invalid drop preview (from `docs/ui/tokens.json`).
  static const String dropInvalidKey = 'drop-invalid';

  /// The fill color for an invalid drop preview (from `docs/ui/tokens.json`).
  static const String dropInvalidFillKey = 'drop-invalid-fill';

  double get _squash => _look.squash;

  /// The radius of each hexagon in logical pixels.
  @override
  double get cellSize => _cellSize;

  @override
  double get largestCell => _look.largestCell;

  @override
  Rect boundsOf(Iterable<List<int>> cells) {
    Rect? bounds;
    for (final cell in cells) {
      final box = Rect.fromCenter(
        center: centreOf(cell),
        width: _cellSize * HexGeometry.sqrt3,
        height: 2 * _cellSize * _squash,
      );
      bounds = bounds?.expandToInclude(box) ?? box;
    }
    return bounds ?? Rect.zero;
  }

  @override
  HexBoardRenderer sized(double cellSize, [Offset origin = Offset.zero]) =>
      HexBoardRenderer(cellSize, origin, look: _look, sprites: _sprites);

  @override
  HexBoardRenderer fitted(BoardView board, Size space) {
    if (board.cells.isEmpty || space.width <= 0 || space.height <= 0) {
      return sized(1);
    }
    final unit = sized(1);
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
    // Room for the plate around the cells and, on a Sort board, for the
    // stacks that rise above their cell.
    final rise = _look.stacks ? .6 : 0.0;
    final width = maxX - minX + HexGeometry.sqrt3 * 1.07;
    final height = maxY - minY + 2.4 * _squash + rise;
    final size = math.min(space.width / width, space.height / height) * 0.95;
    final origin = Offset(
      space.width / 2 - (minX + maxX) / 2 * size,
      space.height / 2 - (minY + maxY) / 2 * size + rise / 2 * size,
    );
    return sized(size, origin);
  }

  /// The centre of the cell [q, r] on screen.
  @override
  Offset centreOf(List<int> position) => HexGeometry.axialToPixel(
    _origin,
    _cellSize,
    _squash,
    position[0],
    position[1],
  );

  @override
  void paint(
    Canvas canvas,
    BoardView board,
    Map<String, Color> palette,
    bool symbols,
  ) {
    paintPlate(canvas, board, palette);
    paintCells(canvas, board, palette, symbols);
  }

  @override
  void paintPlate(Canvas canvas, BoardView board, Map<String, Color> palette) {
    if (board.cells.isNotEmpty) {
      _paintPlate(canvas, _ordered(board), palette);
    }
  }

  static List<CellView> _ordered(BoardView board) =>
      [...board.cells]..sort((a, b) {
        final byRow = a.position[1].compareTo(b.position[1]);
        return byRow != 0 ? byRow : a.position[0].compareTo(b.position[0]);
      });

  @override
  void paintCells(
    Canvas canvas,
    BoardView board,
    Map<String, Color> palette,
    bool symbols, {
    void Function(List<int> position)? over,
  }) {
    for (final cell in _ordered(board)) {
      _look.paintCell(
        canvas,
        _sprites,
        centreOf(cell.position),
        _cellSize,
        cell,
        palette,
        symbols,
      );
      over?.call(cell.position);
    }
  }

  void _paintPlate(
    Canvas canvas,
    List<CellView> cells,
    Map<String, Color> palette,
  ) {
    final relative = [
      for (final cell in cells) centreOf(cell.position) - _origin,
    ];
    var bounds = Rect.fromPoints(relative.first, relative.first);
    for (final c in relative) {
      bounds = bounds.expandToInclude(Rect.fromPoints(c, c));
    }
    final colors = (
      plate: palette[plateKey] ?? const Color(0xFF17191C),
      sideLeft: palette[plateSideLeftKey] ?? const Color(0xFF0F1012),
      sideRight: palette[plateSideRightKey] ?? const Color(0xFF0A0B0C),
      well: _look.stacks
          ? palette[wellKey] ?? const Color(0xFF0E0F11)
          : palette[emptyKey] ?? const Color(0xFF0B0C0E),
    );
    final key = [
      'plate',
      _look.stacks,
      _cellSize.toStringAsFixed(2),
      colors.plate.toARGB32(),
      for (final cell in cells) cell.position.join(','),
    ].join(':');
    _sprites.draw(
      canvas,
      key,
      bounds.inflate(_cellSize * 1.1 + 34),
      _origin,
      (c) => BoardPlatePainter(
        colors,
        stacks: _look.stacks,
      ).paint(c, relative, _cellSize, _squash),
    );
  }

  @override
  void paintSpentCell(Canvas canvas, CellView cell, double amount) {
    if (amount <= 0 || (cell.fills.isEmpty && cell.label.isEmpty)) {
      return;
    }
    _faded(
      canvas,
      amount,
      () => _look.paintSpentCell(
        canvas,
        centreOf(cell.position),
        _cellSize,
        cell,
      ),
    );
  }

  @override
  void paintSpentPiece(
    Canvas canvas,
    PieceView piece,
    Offset at,
    double amount,
  ) {
    if (amount <= 0 || piece.cells.isEmpty) {
      return;
    }
    final middle = _middleOf(piece);
    _faded(canvas, amount, () {
      for (final cell in piece.cells) {
        final centre = at + (centreOf(cell) - _origin) - middle;
        _look.paintSpentCell(
          canvas,
          centre,
          _cellSize,
          CellView(const [0, 0], piece.fills, '', const []),
        );
      }
    });
  }

  static void _faded(Canvas canvas, double amount, VoidCallback paint) {
    if (amount >= 1) {
      paint();
      return;
    }
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, amount));
    paint();
    canvas.restore();
  }

  @override
  Path plateOutline(BoardView board) {
    var path = Path();
    for (final cell in board.cells) {
      path = Path.combine(
        PathOperation.union,
        path,
        HexGeometry.polygon(
          HexGeometry.shape(
            centreOf(cell.position),
            _cellSize * 1.07,
            _squash,
            _cellSize * .14,
          ),
        ),
      );
    }
    return path;
  }

  @override
  void paintPiece(
    Canvas canvas,
    PieceView piece,
    Offset at,
    Map<String, Color> palette, {
    bool symbols = false,
  }) {
    if (piece.cells.isEmpty) {
      return;
    }
    final middle = _middleOf(piece);
    final cells = [...piece.cells]
      ..sort((a, b) {
        final byRow = a[1].compareTo(b[1]);
        return byRow != 0 ? byRow : a[0].compareTo(b[0]);
      });
    for (final cell in cells) {
      _look.paintPieceCell(
        canvas,
        _sprites,
        at + (centreOf(cell) - _origin) - middle,
        _cellSize,
        piece.fills,
        palette,
        symbols: symbols,
      );
    }
  }

  // The prototype holds a piece by the middle of its box, not by the mean
  // of its cells.
  Offset _middleOf(PieceView piece) => boundsOf(piece.cells).center - _origin;

  /// Screen offset from [at] (the visual center passed to [paintPiece]) to the
  /// center of [relativeCell] within [piece].
  @override
  Offset pieceCellOffset(PieceView piece, List<int> relativeCell) {
    if (piece.cells.isEmpty) {
      return Offset.zero;
    }
    return (centreOf(relativeCell) - _origin) - _middleOf(piece);
  }

  @override
  bool get stacks => _look.stacks;

  @override
  void paintSheen(
    Canvas canvas,
    List<List<int>> cells,
    Color tint,
    double progress,
  ) {
    if (cells.isEmpty) {
      return;
    }
    final centres = [for (final cell in cells) centreOf(cell)];
    final rt = _cellSize * _look.tileShare;
    final clip = Path();
    for (final c in centres) {
      clip.addPolygon(
        HexGeometry.vertices(c.translate(0, -rt * .1), rt, _look.squash),
        true,
      );
    }
    final xs = centres.map((c) => c.dx);
    final ys = centres.map((c) => c.dy);
    final x0 = xs.reduce(math.min) - _cellSize;
    final x1 = xs.reduce(math.max) + _cellSize;
    final y0 = ys.reduce(math.min) - _cellSize;
    final y1 = ys.reduce(math.max) + _cellSize;
    final c = x0 - (x1 - x0) * .3 + (x1 - x0) * 1.6 * progress;
    final hl = OnixColors.highlight(tint);
    canvas
      ..save()
      ..clipPath(clip)
      ..drawRect(
        Rect.fromLTRB(x0, y0, x1, y1),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            Offset(c - 40, y0),
            Offset(c + 40, y1),
            [
              hl.withValues(alpha: 0),
              hl.withValues(alpha: .55),
              hl.withValues(alpha: 0),
            ],
            const [0, .5, 1],
          ),
      )
      ..restore();
  }

  @override
  double get liftScale => _look.stacks ? OnixMotion.liftScale : 1;

  @override
  double get liftRise => OnixMotion.liftY + (_look.stacks ? 0 : _cellSize);

  DragMarksPainter get _marks => DragMarksPainter(_cellSize, _squash);

  (int, int) _axial(List<int> cell) => (cell[0], cell[1]);

  /// Marks where a dragged piece would land with the prototype's G3
  /// silhouette, or where it does not fit with the dashed `drop-invalid`
  /// outline and a cross on each blocked cell (FR-32, FR-41, NFR-07c).
  @override
  void paintPreview(
    Canvas canvas,
    Iterable<List<int>> cells,
    bool valid,
    Map<String, Color> palette, {
    String fill = '',
    Iterable<List<int>> blocked = const [],
    double opacity = 1,
  }) {
    if (valid && _look.stacks) {
      _marks.paintLanding(
        canvas,
        [for (final cell in cells) centreOf(cell)],
        palette[fill] ?? palette[dropValidKey] ?? DragMarksPainter.ivory,
        opacity,
      );
      return;
    }
    if (valid) {
      _marks.paintFits(
        canvas,
        [for (final cell in cells) _axial(cell)],
        (cell) => centreOf([cell.$1, cell.$2]),
        palette[fill] ?? palette[dropValidKey] ?? DragMarksPainter.ivory,
        opacity,
      );
      return;
    }
    _marks.paintDoesNotFit(
      canvas,
      [for (final cell in cells) centreOf(cell)],
      [for (final cell in blocked) centreOf(cell)],
      palette[dropInvalidFillKey] ?? const Color(0x1AE07A62),
      opacity,
    );
  }

  @override
  void paintRowFrame(
    Canvas canvas,
    List<int> first,
    List<int> last,
    double opacity,
  ) => _marks.paintRowFrame(canvas, centreOf(first), centreOf(last), opacity);

  @override
  void paintRing(Canvas canvas, List<int> position, double progress) =>
      _marks.paintRing(canvas, centreOf(position), progress);

  @override
  void paintTrayWell(Canvas canvas, Offset at, Map<String, Color> palette) {
    if (_look.stacks) {
      BoardPalette.trayOf(palette)
          .paintStackSlot(canvas, at, _cellSize * _look.tileShare * 1.07);
    }
  }

  @override
  void paintPieceShadow(
    Canvas canvas,
    PieceView piece,
    Offset at,
    double opacity,
  ) => _marks.paintShadow(
    canvas,
    [for (final cell in piece.cells) at + pieceCellOffset(piece, cell)],
    _cellSize * _look.tileShare,
    opacity,
  );

  @override
  Offset stackTileCentre(List<int> position, int level) =>
      _look.tileCentre(centreOf(position), _cellSize, level);

  @override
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
  }) => _look.paintLooseTile(
    canvas,
    _sprites,
    at,
    _cellSize,
    fill,
    palette,
    light: light,
    scale: scale,
    opacity: opacity,
    flip: flip,
    angle: angle,
    across: across,
    oldLabel: oldLabel,
    labelScale: labelScale,
    labelOpacity: labelOpacity,
    symbols: symbols,
  );

  @override
  void paintSlotOutline(Canvas canvas, PieceView piece, Offset at) {
    // A Sort slot shows only its empty well (specification §7.1).
    if (_look.stacks) {
      return;
    }
    _marks.paintSlot(canvas, [
      for (final cell in piece.cells) at + pieceCellOffset(piece, cell),
    ]);
  }

  @override
  bool hitsCell(Offset position, BoardView board) {
    final cell = cellAt(position, board);
    return board.cells.any(
      (c) => c.position[0] == cell[0] && c.position[1] == cell[1],
    );
  }

  @override
  List<int> cellAt(Offset position, BoardView board) {
    final (q, r) = HexGeometry.pixelToAxial(
      position,
      _origin,
      _cellSize,
      _squash,
    );
    return [q, r];
  }

  @override
  bool isSwipe(Offset gesture) => gesture.distance >= OnixMotion.swipeMin;

  /// The direction, 0 (east) to 5 counterclockwise, whose neighbour lies
  /// closest to the gesture on the squashed board (specification §7.5).
  @override
  int directionOf(Offset gesture) {
    var best = 0;
    var bestDot = -double.infinity;
    for (var k = 0; k < 6; k++) {
      final angle = k * math.pi / 3;
      final v = Offset(math.cos(angle), -math.sin(angle) * _squash);
      final dot = (v.dx * gesture.dx + v.dy * gesture.dy) / v.distance;
      if (dot > bestDot) {
        bestDot = dot;
        best = k;
      }
    }
    return best;
  }
}
