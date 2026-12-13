import 'package:material_ui/material_ui.dart';

import '../rendering/onix/hex_geometry.dart';
import '../rendering/onix/line_tile_painter.dart';
import '../rendering/onix/sort_tile_painter.dart';

/// How a level game draws its levels on the level select: the camera, the
/// plate and the tile of a level. The composition root picks one per game
/// (C-31), so the screen never asks which game is showing.
abstract interface class ILevelTileLook {
  /// The camera squash of the board.
  double get squash;

  /// Whether the board is a Sort board (its plate and wells differ).
  bool get stacks;

  /// How far, in cell radii, a tile rises above its cell.
  double get headroom;

  /// The size of what is written on a tile, as a share of the flat tile's.
  double get inkScale;

  /// Draws the tile of [color] of the cell of [radius] centred on [at], for a
  /// level with [stars] earned (0 when not completed), and answers the centre
  /// of its face.
  Offset paint(Canvas canvas, Offset at, double radius, Color color, int stars);
}

/// A flat tile with an outline, as on a Hexa Fit board.
class FlatLevelTileLook implements ILevelTileLook {
  /// The look.
  const FlatLevelTileLook();

  @override
  double get squash => HexGeometry.boardSquash;

  @override
  bool get stacks => false;

  @override
  double get headroom => .12;

  @override
  double get inkScale => 1;

  @override
  Offset paint(
    Canvas canvas,
    Offset at,
    double radius,
    Color color,
    int stars,
  ) {
    final painter = LineTilePainter(radius * .9);
    painter.paint(canvas, at, color);
    return painter.faceCentre(at);
  }
}

/// A stack of as many tiles as stars earned, one when the level is not
/// completed, as on a Hexa Sort board.
class StackLevelTileLook implements ILevelTileLook {
  /// The look.
  const StackLevelTileLook();

  @override
  double get squash => HexGeometry.sortSquash;

  @override
  bool get stacks => true;

  @override
  double get headroom => .4;

  @override
  double get inkScale => .92;

  @override
  Offset paint(
    Canvas canvas,
    Offset at,
    double radius,
    Color color,
    int stars,
  ) {
    final painter = SortTilePainter(radius * .86);
    final tiles = stars < 1 ? 1 : stars;
    painter.paintShadow(canvas, at);
    for (var i = 0; i < tiles; i++) {
      painter.paintTile(
        canvas,
        painter.tileCentre(at, i),
        color,
        face: i == tiles - 1,
      );
    }
    return painter.tileCentre(at, tiles - 1);
  }
}
