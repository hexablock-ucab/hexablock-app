import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_colors.dart';
import 'onix_paint.dart';
import 'raised_tile.dart';

/// One tile of a Sort stack: its color and its symbol.
typedef SortTile = ({Color color, OnixSymbol symbol});

/// Draws the Hexa Sort stacks in style B (specification §5.2): the
/// prototype's `stack8`, with tiles of [radius] (0.84 × the board's), sides
/// 0.19 R high and the symbol and count on the top tile only.
class SortTilePainter {
  /// A painter of tiles of [radius] seen by the Sort camera.
  const SortTilePainter(this.radius, {this.squash = HexGeometry.sortSquash});

  /// The radius of a tile.
  final double radius;

  /// The camera squash.
  final double squash;

  /// The height of one tile's sides.
  double get depth => radius * .19;

  double get _corner => radius * .14;

  /// The centre of the face of the tile at [level] (0 at the bottom) of the
  /// stack standing at [at].
  Offset tileCentre(Offset at, int level) =>
      Offset(at.dx, at.dy + depth * .2 - (level + 1) * depth);

  /// The blurred shadow the stack standing at [at] casts.
  void paintShadow(Canvas canvas, Offset at) {
    final base = at.dy + depth * .2;
    OnixPaint.shadow(
      canvas,
      HexGeometry.shape(
        Offset(at.dx + 3, base + 3 + depth * .6),
        radius * 1.02,
        squash,
        _corner,
      ),
      .6,
    );
  }

  /// One tile of [color] with its face at [centre]: its sides and, when
  /// [face], its face.
  void paintTile(
    Canvas canvas,
    Offset centre,
    Color color, {
    bool face = true,
  }) {
    final shape = HexGeometry.shape(centre, radius, squash, _corner);
    RaisedTile.paintSides(canvas, shape, color, depth);
    if (face) {
      RaisedTile.paintFace(canvas, shape, color, centre, radius, squash);
    }
  }

  /// The [symbol] of a tile of [color] whose face is at [centre].
  void paintSymbol(
    Canvas canvas,
    Offset centre,
    OnixSymbol symbol,
    Color color,
  ) => OnixPaint.symbol(
    canvas,
    symbol,
    centre.translate(0, -radius * .28),
    radius * .255,
    squash,
    OnixColors.symbol(color),
    OnixColors.inkShadow(color),
  );

  /// The [count] of the top block of a tile of [color] whose face is at
  /// [centre].
  void paintCount(Canvas canvas, Offset centre, String count, Color color) =>
      OnixPaint.number(
        canvas,
        count,
        centre.dx,
        centre.dy + radius * .45,
        radius * .46,
        OnixColors.ink(color),
        OnixColors.inkShadow(color),
      );

  /// The whole stack of [tiles], bottom to top, standing at [at], with
  /// [count] (the size of its top block, as the engine gives it) on top.
  void paintStack(
    Canvas canvas,
    Offset at,
    List<SortTile> tiles,
    String count,
  ) {
    if (tiles.isEmpty) {
      return;
    }
    paintShadow(canvas, at);
    for (var i = 0; i < tiles.length; i++) {
      final top = i == tiles.length - 1;
      paintTile(canvas, tileCentre(at, i), tiles[i].color, face: top);
    }
    final top = tiles.last;
    final centre = tileCentre(at, tiles.length - 1);
    paintSymbol(canvas, centre, top.symbol, top.color);
    if (count.isNotEmpty) {
      paintCount(canvas, centre, count, top.color);
    }
  }
}
