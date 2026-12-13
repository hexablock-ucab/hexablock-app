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

  /// The largest cell radius the tiles are drawn at (spec §6.4).
  double get largestCell;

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
  /// cells of [radius]; [symbols] adds the color symbols.
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette, {
    bool symbols = false,
  });

  /// Draws what [cell] holds as it looks in a lost game, in graphite (spec
  /// §7.6), on a cell of [radius] centred on [centre].
  void paintSpentCell(
    Canvas canvas,
    Offset centre,
    double radius,
    CellView cell,
  );

  /// The centre of the tile at [level] (0 is the bottom) of the stack on the
  /// cell centred on [centre]; [centre] itself for a look without stacks.
  Offset tileCentre(Offset centre, double radius, int level);

  /// Draws one [fill] tile apart from its stack, centred on [at]: flying
  /// (squashed to [flip] along [angle]), lit ([light] 0 to 1 toward its
  /// lighter tone) or shrinking to [scale]. A Merge tile shows the number
  /// [fill], stretched [flip] along [angle] and [across] it, with
  /// [oldLabel] fading out ([labelOpacity]) before the number grows from
  /// [labelScale] (spec §7.5).
  void paintLooseTile(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset at,
    double radius,
    String fill,
    Map<String, Color> palette, {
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
  double get largestCell => 42;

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
    final tileBox = _tileBox(painter);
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
    final size = rt.toStringAsFixed(2);
    for (var i = 0; i < fills.length; i++) {
      final top = i == fills.length - 1;
      final color = palette[fills[i]] ?? const Color(0xFF888888);
      sprites.draw(
        canvas,
        top ? _topKey(color, size) : 'sort-side:${color.toARGB32()}:$size',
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

  /// The room a tile of [painter] takes around its centre.
  Rect _tileBox(SortTilePainter painter) => Rect.fromLTWH(
    -painter.radius - 3,
    -painter.radius * squash - 3,
    2 * painter.radius + 6,
    2 * painter.radius * squash + painter.depth + 7,
  );

  // The same image for the tile on top of a stack and for one in motion.
  static String _topKey(Color color, String size) =>
      'sort-top:${color.toARGB32()}:$size';

  @override
  void paintSpentCell(
    Canvas canvas,
    Offset centre,
    double radius,
    CellView cell,
  ) {
    final painter = SortTilePainter(radius * tileScale);
    for (var i = 0; i < cell.fills.length; i++) {
      painter.paintTile(
        canvas,
        painter.tileCentre(centre, i),
        OnixColors.spentFace,
        face: i == cell.fills.length - 1,
      );
    }
  }

  @override
  Offset tileCentre(Offset centre, double radius, int level) =>
      SortTilePainter(radius * tileScale).tileCentre(centre, level);

  @override
  void paintLooseTile(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset at,
    double radius,
    String fill,
    Map<String, Color> palette, {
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
  }) {
    if (scale <= 0 || opacity <= 0) {
      return;
    }
    final painter = SortTilePainter(radius * tileScale);
    final color = palette[fill] ?? const Color(0xFF888888);
    // The lighter tone of the anticipation (§7.2): +.13 lightness, +.02
    // saturation; +.06 for a light color such as Bone.
    final lit = OnixColors.shade(
      color,
      OnixColors.isLight(color) ? .06 : .13,
      .02,
    );
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..scale(flip < .1 ? .1 : flip, 1)
      ..rotate(-angle)
      ..scale(scale, scale);
    final box = _tileBox(painter);
    final size = painter.radius.toStringAsFixed(2);
    void draw(Color tone, double share) => sprites.draw(
      canvas,
      _topKey(tone, size),
      box,
      Offset.zero,
      (c) => painter.paintTile(c, Offset.zero, tone),
      opacity: share,
    );
    // Two images whose mix is the tile lit by [light] and faded to
    // [opacity], without a layer: the lit one covers its share of the other.
    final over = light.clamp(0.0, 1.0) * opacity;
    if (over < 1) {
      draw(color, (opacity - over) / (1 - over));
    }
    if (over > 0) {
      draw(lit, over);
    }
    canvas.restore();
  }

  @override
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette, {
    bool symbols = false,
  }) => paintCell(
    canvas,
    sprites,
    centre,
    radius,
    CellView(const [0, 0], fills, '${_topRun(fills)}', const []),
    palette,
    true,
  );

  // The size of the top block: the number every stack shows, on the board
  // and off it.
  static int _topRun(List<String> fills) {
    var run = 0;
    for (final fill in fills.reversed) {
      if (fill != fills.last) {
        break;
      }
      run++;
    }
    return run;
  }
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
  double get largestCell => 44;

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
  void paintSpentCell(
    Canvas canvas,
    Offset centre,
    double radius,
    CellView cell,
  ) {
    final value = int.tryParse(cell.label);
    if (value != null && value >= 2) {
      MergeTilePainter(
        radius,
        _colors,
        squash: squash,
      ).paintSpent(canvas, centre, value);
    }
  }

  @override
  Offset tileCentre(Offset centre, double radius, int level) => centre;

  @override
  void paintLooseTile(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset at,
    double radius,
    String fill,
    Map<String, Color> palette, {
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
  }) {
    final value = int.tryParse(fill);
    if (value == null || scale <= 0 || opacity <= 0) {
      return;
    }
    final painter = MergeTilePainter(radius, _colors, squash: squash);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..scale(flip, across)
      ..rotate(-angle)
      ..scale(scale, scale);
    final layer = opacity < 1;
    if (layer) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    }
    painter.paintBody(canvas, Offset.zero, value);
    if (light > 0) {
      // The flash of a merge: the same body added on top (the prototype's
      // `lighter` composite at the flash's alpha).
      canvas.saveLayer(
        null,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = Color.fromRGBO(0, 0, 0, light.clamp(0, 1)),
      );
      painter.paintBody(canvas, Offset.zero, value);
      canvas.restore();
    }
    final old = int.tryParse(oldLabel);
    final face = painter.faceCentre(Offset.zero, value);
    canvas
      ..save()
      ..translate(face.dx, face.dy)
      ..scale(labelScale, labelScale)
      ..translate(-face.dx, -face.dy);
    if (old != null) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, labelOpacity.clamp(0, 1)),
      );
      painter.paintNumberOf(canvas, Offset.zero, old, on: value);
      canvas.restore();
    } else {
      painter.paintNumber(canvas, Offset.zero, value);
    }
    canvas.restore();
    if (layer) {
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  void paintPieceCell(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    List<String> fills,
    Map<String, Color> palette, {
    bool symbols = false,
  }) {}
}

/// Hexa Lines and Hexa Fit: tiles of style 7, outlined in their own color.
class OutlineTileLook implements ITileLook {
  /// The look with tiles of [tileScale] × the cell radius (0.88 in Lines,
  /// 0.9 in Fit); [tileKeyOf] maps a palette key to its tile color name,
  /// for the symbols.
  const OutlineTileLook(
    this.tileScale, {
    this.largestCell = 44,
    this.tileKeyOf = _sameKey,
  });

  @override
  final double largestCell;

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
    _tile(canvas, sprites, centre, radius, cell.fills.last, palette, symbols);
  }

  @override
  void paintSpentCell(
    Canvas canvas,
    Offset centre,
    double radius,
    CellView cell,
  ) {
    if (cell.fills.isNotEmpty) {
      LineTilePainter(
        radius * tileScale,
        squash: squash,
      ).paint(canvas, centre, OnixColors.spentFace);
    }
  }

  @override
  Offset tileCentre(Offset centre, double radius, int level) => centre;

  @override
  void paintLooseTile(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset at,
    double radius,
    String fill,
    Map<String, Color> palette, {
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
  }) {
    if (scale <= 0 || opacity <= 0) {
      return;
    }
    _tile(
      canvas,
      sprites,
      at,
      radius,
      fill,
      palette,
      symbols,
      scale: scale,
      opacity: opacity,
    );
    if (light > 0) {
      // The flash of a clearing line or a completed figure: the same tile
      // added on top at [light] (the prototype's `lighter` composite).
      _tile(
        canvas,
        sprites,
        at,
        radius,
        fill,
        palette,
        symbols,
        scale: scale,
        opacity: light.clamp(0, 1) * opacity,
        blend: BlendMode.plus,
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
    Map<String, Color> palette, {
    bool symbols = false,
  }) => _tile(canvas, sprites, centre, radius, fills.last, palette, symbols);

  OnixSymbol? _symbolOf(String key, bool symbols) =>
      symbols ? OnixSymbol.ofKey(tileKeyOf(key)) : null;

  void _tile(
    Canvas canvas,
    TileSpriteCache sprites,
    Offset centre,
    double radius,
    String key,
    Map<String, Color> palette,
    bool symbols, {
    double scale = 1,
    double opacity = 1,
    BlendMode blend = BlendMode.srcOver,
  }) {
    final rt = radius * tileScale;
    final color = palette[key] ?? const Color(0xFF888888);
    final painter = LineTilePainter(rt, squash: squash);
    final symbol = _symbolOf(key, symbols);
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
      scale: scale,
      opacity: opacity,
      blend: blend,
    );
  }
}
