import 'package:hexablock_engine/hexablock_engine.dart';

/// Where to anchor a piece so that its middle cell lands on [tapped].
///
/// A piece is placed by its origin, which is one of its end cells, so a
/// player who drops where the piece should go would see it land shifted. The
/// middle cell is the one closest to all the others (hex distance), the
/// first in order on a tie; the anchor is [tapped] minus that cell, so
/// `cellsAt(anchor)` covers [tapped] with the middle of the piece.
Coordinate dropAnchor(Iterable<Coordinate> cells, List<int> tapped) {
  final pairs = [
    for (final cell in cells)
      [for (var i = 0; i < cell.dimension; i++) cell.component(i)],
  ];
  if (pairs.isEmpty) {
    return Coordinate(tapped);
  }
  final middle = dropMiddleCell(pairs);
  return Coordinate([
    for (var i = 0; i < tapped.length; i++)
      tapped[i] - (i < middle.length ? middle[i] : 0),
  ]);
}

/// The cell of [cells] closest to all the others (first in order on a tie):
/// the cell of the piece that lands directly on the target cell.
List<int> dropMiddleCell(List<List<int>> cells) {
  if (cells.isEmpty) {
    return const [0, 0];
  }
  final shape = cells.toList()
    ..sort((a, b) {
      final first = a[0].compareTo(b[0]);
      return first != 0 ? first : a[1].compareTo(b[1]);
    });
  var middle = shape.first;
  var best = -1;
  for (final cell in shape) {
    var total = 0;
    for (final other in shape) {
      total += _distance(cell, other);
    }
    if (best < 0 || total < best) {
      best = total;
      middle = cell;
    }
  }
  return List<int>.unmodifiable(middle);
}

/// The board cell positions that a piece with relative [cells] covers when
/// dropped onto [target], matching [dropAnchor].
List<List<int>> dropFootprint(List<List<int>> cells, List<int> target) {
  if (cells.isEmpty) {
    return const [];
  }
  final middle = dropMiddleCell(cells);
  return [
    for (final cell in cells)
      [
        for (var i = 0; i < cell.length && i < target.length; i++)
          cell[i] + target[i] - middle[i],
      ],
  ];
}

int _distance(List<int> a, List<int> b) {
  final dq = a[0] - b[0];
  final dr = a[1] - b[1];
  return (dq.abs() + dr.abs() + (dq + dr).abs()) ~/ 2;
}
