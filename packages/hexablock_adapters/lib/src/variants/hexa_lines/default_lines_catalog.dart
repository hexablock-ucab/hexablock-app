import 'package:hexablock_engine/hexablock_engine.dart';

/// Default Hexa Lines piece catalog covering 1- to 5-cell poly-hexes across
/// the tile palette (FR-31, LINES-4, LINES-5, LINES-7).
List<LinesPiece> defaultLinesCatalog([ITopology? topology]) {
  final topo = topology ?? HexTopology();
  LinesPiece piece(List<List<int>> coords, TileColor color) =>
      LinesPiece(Shape({for (final c in coords) Coordinate(c)}, topo), color);
  return List<LinesPiece>.unmodifiable([
    // 1-cell dot
    piece([
      [0, 0],
    ], TileColor.red),
    // 2-cell pairs along the 3 hex axes
    piece([
      [0, 0],
      [1, 0],
    ], TileColor.orange),
    piece([
      [0, 0],
      [0, 1],
    ], TileColor.green),
    piece([
      [0, 0],
      [1, -1],
    ], TileColor.cyan),
    // 3-cell straight lines
    piece([
      [0, 0],
      [1, 0],
      [2, 0],
    ], TileColor.violet),
    piece([
      [0, 0],
      [0, 1],
      [0, 2],
    ], TileColor.yellow),
    piece([
      [0, 0],
      [1, -1],
      [2, -2],
    ], TileColor.red),
    // 3-cell triangles and bends
    piece([
      [0, 0],
      [1, 0],
      [0, 1],
    ], TileColor.orange),
    piece([
      [0, 0],
      [1, 0],
      [1, -1],
    ], TileColor.green),
    piece([
      [0, 0],
      [0, 1],
      [-1, 1],
    ], TileColor.cyan),
    // 4-cell lines and diamonds
    piece([
      [0, 0],
      [1, 0],
      [2, 0],
      [3, 0],
    ], TileColor.violet),
    piece([
      [0, 0],
      [0, 1],
      [0, 2],
      [0, 3],
    ], TileColor.yellow),
    piece([
      [0, 0],
      [1, -1],
      [2, -2],
      [3, -3],
    ], TileColor.red),
    piece([
      [0, 0],
      [1, 0],
      [0, 1],
      [1, 1],
    ], TileColor.orange),
    piece([
      [0, 0],
      [1, 0],
      [2, 0],
      [1, 1],
    ], TileColor.green),
    piece([
      [0, 0],
      [1, 0],
      [0, 1],
      [-1, 1],
    ], TileColor.cyan),
    // 5-cell arch and cluster
    piece([
      [0, 0],
      [1, 0],
      [2, 0],
      [0, 1],
      [0, 2],
    ], TileColor.violet),
    piece([
      [0, 0],
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ], TileColor.yellow),
  ]);
}
