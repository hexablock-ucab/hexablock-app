import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import 'hex_geometry.dart';
import 'line_tile_painter.dart';
import 'merge_tile_painter.dart';
import 'onix_colors.dart';
import 'onix_paint.dart';
import 'sort_tile_painter.dart';
import 'tile_sprite_cache.dart';

/// How the tiles of one kind of game look on the Ónix board (specification
/// §5.2): the camera, the plate and how a cell's fills and label become a
/// drawn tile. The composition root picks one per game (C-31), so the board
/// renderer and the game screen never ask which game is playing.
abstract interface class ITileLook {
  /// The camera squash of the board.
  double get squash;

  /// Whether the board is a Sort board (its plate and wells differ).
  bool get stacks;

  /// The radius of a tile as a share of the cell radius.
  double get tileShare;

  /// Draws the content of [cell], whose cell of [radius] is centred on
  /// [centre]; [symbols] adds the color symbols (FR-18).
  void paintCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    CellView cell,
    Map<String, Color> palette,
    bool symbols,
  );

  /// Draws one cell of a tray piece whose cells carry [fills] bottom to top
  /// (one fill, or a whole Sort stack), centred on [centre], on a board with
  /// cells of [radius].
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette,
  );
}

/// Resolves the color and symbol of a palette key.
typedef TileKeyResolver = String Function(String key);

String _sameKey(String key) => key;

/// Hexa Sort: stacks of style B, symbol and block count on top.
class StackTileLook implements ITileLook {
  /// The look of the Sort boards.
  const StackTileLook();

  /// The tile radius as a share of the cell radius.
  static const double tileScale = .84;

  @override
  double get squash => HexGeometry.sortSquash;

  @override
  double get tileShare => tileScale;

  @override
  bool get stacks => true;

  @override
  void paintCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    CellView cell,
    Map<String, Color> palette,
    bool symbols,
  ) {
    if (cell.fills.isEmpty) {
      return;
    }
    final painter = SortTilePainter(radius * tileScale);
    final rt = painter.radius;
    final t = painter.depth;
    final tileBox = Rect.fromLTWH(
      -rt - 3,
      -rt * squash - 3,
      2 * rt + 6,
      2 * rt * squash + t + 7,
    );
    sprites.draw(
      canvas,
      'sort-shadow:${rt.toStringAsFixed(2)}',
      Rect.fromLTWH(
        -rt - 12,
        -rt * squash - 10 + t * .2,
        2 * rt + 30,
        2 * rt * squash + t + 28,
      ),
      centre,
      (c) => painter.paintShadow(c, Offset.zero),
    );
    final fills = cell.fills;
    for (var i = 0; i < fills.length; i++) {
      final top = i == fills.length - 1;
      final color = palette[fills[i]] ?? const Color(0xFF888888);
      sprites.draw(
        canvas,
        'sort-${top ? 'top' : 'side'}:${color.toARGB32()}:${rt.toStringAsFixed(2)}',
        tileBox,
        painter.tileCentre(centre, i),
        (c) => painter.paintTile(c, Offset.zero, color, face: top),
      );
    }
    final topKey = fills.last;
    final color = palette[topKey] ?? const Color(0xFF888888);
    final face = painter.tileCentre(centre, fills.length - 1);
    final symbol = OnixSymbol.ofKey(topKey);
    if (symbol != null) {
      sprites.draw(
        canvas,
        'sort-symbol:$topKey:${color.toARGB32()}:${rt.toStringAsFixed(2)}',
        tileBox,
        face,
        (c) => painter.paintSymbol(c, Offset.zero, symbol, color),
      );
    }
    if (cell.label.isNotEmpty) {
      sprites.draw(
        canvas,
        'sort-count:${cell.label}:${color.toARGB32()}:${rt.toStringAsFixed(2)}',
        tileBox,
        face,
        (c) => painter.paintCount(c, Offset.zero, cell.label, color),
      );
    }
  }

  @override
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette,
  ) => paintCell(
    canvas,
    sprites,
    centre,
    radius,
    CellView(const [0, 0], fills, '', const []),
    palette,
    true,
  );
}

/// Hexa Merge: tiles of style B colored by their value, number on top.
class NumberTileLook implements ITileLook {
  /// The look of the Merge boards.
  NumberTileLook()
    : _colors = OnixColors.fromTokens(designColorsByTheme['dark']!);

  // The tiles are the graphite object of the game: the same in both themes
  // (specification §14.1).
  final OnixColors _colors;

  @override
  double get squash => HexGeometry.boardSquash;

  @override
  bool get stacks => false;

  // Merge tiles are never dragged; they fill the cell.
  @override
  double get tileShare => 1;

  @override
  void paintCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    CellView cell,
    Map<String, Color> palette,
    bool symbols,
  ) {
    final value = int.tryParse(cell.label);
    if (value == null || value < 2) {
      return;
    }
    final painter = MergeTilePainter(radius, _colors, squash: squash);
    final depth = radius * .38 * HexGeometry.cosOf(squash) / .6;
    final box = Rect.fromLTWH(
      -radius - 6,
      -radius * squash - depth - 6,
      2 * radius + 20,
      2 * radius * squash + depth + 22,
    );
    final size = radius.toStringAsFixed(2);
    sprites.draw(
      canvas,
      'merge:$value:$size',
      box,
      centre,
      (c) => painter.paintBody(c, Offset.zero, value),
    );
    sprites.draw(
      canvas,
      'merge-number:$value:$size',
      box,
      centre,
      (c) => painter.paintNumber(c, Offset.zero, value),
    );
  }

  @override
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette,
  ) {}
}

/// Hexa Lines and Hexa Fit: tiles of style 7, outlined in their own color.
class OutlineTileLook implements ITileLook {
  /// The look with tiles of [tileScale] × the cell radius (0.88 in Lines,
  /// 0.9 in Fit); [tileKeyOf] maps a palette key to its tile color name,
  /// for the symbols.
  const OutlineTileLook(this.tileScale, {this.tileKeyOf = _sameKey});

  /// The tile radius as a share of the cell radius.
  final double tileScale;

  /// The tile color name of a palette key.
  final TileKeyResolver tileKeyOf;

  @override
  double get squash => HexGeometry.boardSquash;

  @override
  bool get stacks => false;

  @override
  double get tileShare => tileScale;

  @override
  void paintCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    CellView cell,
    Map<String, Color> palette,
    bool symbols,
  ) {
    if (cell.fills.isEmpty) {
      return;
    }
    _tile(
      canvas,
      sprites,
      centre,
      radius,
      cell.fills.last,
      palette,
      symbols ? OnixSymbol.ofKey(tileKeyOf(cell.fills.last)) : null,
    );
  }

  @override
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette,
  ) => _tile(canvas, sprites, centre, radius, fills.last, palette, null);

  void _tile(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    String key,
    Map<String, Color> palette,
    OnixSymbol? symbol,
  ) {
    final rt = radius * tileScale;
    final color = palette[key] ?? const Color(0xFF888888);
    final painter = LineTilePainter(rt, squash: squash);
    sprites.draw(
      canvas,
      'line:${color.toARGB32()}:${symbol?.name}:${rt.toStringAsFixed(2)}',
      Rect.fromLTWH(
        -rt - 6,
        -rt * squash - rt * .3 - 6,
        2 * rt + 18,
        2 * rt * squash + rt * .3 + 20,
      ),
      centre,
      (c) => painter.paint(c, Offset.zero, color, symbol: symbol),
    );
  }
}
