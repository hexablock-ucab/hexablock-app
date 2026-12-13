import 'package:material_ui/material_ui.dart';

import 'hex_geometry.dart';
import 'onix_colors.dart';
import 'onix_paint.dart';
import 'raised_tile.dart';

/// Draws the Hexa Merge tiles in style B (specification §5.2, table 3.2):
/// the prototype's `mtileBody` and `numSvg`. Each lap of the color cycle
/// raises the sides and, from the second, adds a hexagonal ring.
class MergeTilePainter {
  /// A painter of tiles of [radius] (the board's) with the colors of
  /// [colors].
  const MergeTilePainter(
    this.radius,
    this.colors, {
    this.squash = HexGeometry.boardSquash,
  });

  /// The radius of a tile.
  final double radius;

  /// The color derivations of the theme.
  final OnixColors colors;

  /// The camera squash.
  final double squash;

  double get _corner => radius * .14;

  double _depth(int lap) =>
      radius * (.2 + .09 * lap) * HexGeometry.cosOf(squash) / .6;

  /// The centre of the face of the tile of [value] standing at [at].
  Offset faceCentre(Offset at, int value) {
    final depth = _depth(colors.mergeTile(value).lap);
    return at.translate(0, depth * .2 - depth);
  }

  /// The body of the tile of [value] standing at [at]: shadow, sides, face
  /// and, from the second lap, the ring.
  void paintBody(Canvas canvas, Offset at, int value) {
    final tile = colors.mergeTile(value);
    final depth = _depth(tile.lap);
    final centre = faceCentre(at, value);
    final shape = HexGeometry.shape(centre, radius, squash, _corner);
    OnixPaint.shadow(
      canvas,
      HexGeometry.shape(
        Offset(at.dx + 2.6, at.dy + depth * .2 + 2.6 * squash / .8),
        radius * 1.02,
        squash,
        _corner,
      ),
      .55,
    );
    RaisedTile.paintSides(canvas, shape, tile.color, depth);
    RaisedTile.paintFace(canvas, shape, tile.color, centre, radius, squash);
    if (tile.lap >= 1) {
      OnixPaint.outline(
        canvas,
        HexGeometry.shape(centre, radius * .7, squash, radius * .09),
        OnixColors.ink(tile.color).withValues(alpha: .5),
        .8,
      );
    }
  }

  /// The tile of [value] of a lost game, in graphite (spec §7.6).
  void paintSpent(Canvas canvas, Offset at, int value) {
    final tile = colors.mergeTile(value);
    final centre = faceCentre(at, value);
    final shape = HexGeometry.shape(centre, radius, squash, _corner);
    RaisedTile.paintSides(
      canvas,
      shape,
      OnixColors.spentFace,
      _depth(tile.lap),
    );
    RaisedTile.paintFace(
      canvas,
      shape,
      OnixColors.spentFace,
      centre,
      radius,
      squash,
    );
    final size = radius * tile.numberSize;
    OnixPaint.number(
      canvas,
      OnixColors.mergeLabel(value),
      centre.dx,
      centre.dy + size * .36,
      size,
      OnixColors.spentInk,
      OnixColors.spentFace,
    );
  }

  /// The engraved number of the tile of [value] standing at [at].
  void paintNumber(Canvas canvas, Offset at, int value) =>
      paintNumberOf(canvas, at, value, on: value);

  /// The number [value] at its own size on the face of the tile [on], the
  /// old number of a merge before it swaps (spec §7.5).
  void paintNumberOf(Canvas canvas, Offset at, int value, {required int on}) {
    final tile = colors.mergeTile(on);
    final size = radius * colors.mergeTile(value).numberSize;
    final centre = faceCentre(at, on);
    OnixPaint.number(
      canvas,
      OnixColors.mergeLabel(value),
      centre.dx,
      centre.dy + size * .36,
      size,
      OnixColors.ink(tile.color),
      OnixColors.inkShadow(tile.color),
    );
  }

  /// The whole tile of [value] standing at [at].
  void paint(Canvas canvas, Offset at, int value) {
    paintBody(canvas, at, value);
    paintNumber(canvas, at, value);
  }
}
