import 'package:hexablock_engine/hexablock_engine.dart';

/// Where to anchor a piece so that its middle cell lands on [tapped].
///
/// A piece is placed by its origin, which is one of its end cells, so a
/// player who taps where the piece should go would see it land shifted. The
/// middle cell is the one closest to all the others (hex distance), the
/// first in order on a tie; the anchor is [tapped] minus that cell, so
/// `cellsAt(anchor)` covers [tapped] with the middle of the piece.
Coordinate dropAnchor(Iterable<Coordinate> cells, List<int> tapped) {
  final shape = cells.toList()
    ..sort((a, b) {
      final first = a.component(0).compareTo(b.component(0));
      return first != 0 ? first : a.component(1).compareTo(b.component(1));
    });
  if (shape.isEmpty) {
    return Coordinate(tapped);
  }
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
  return Coordinate([
    tapped[0] - middle.component(0),
    tapped[1] - middle.component(1),
  ]);
}

int _distance(Coordinate a, Coordinate b) {
  final dq = a.component(0) - b.component(0);
  final dr = a.component(1) - b.component(1);
  return (dq.abs() + dr.abs() + (dq + dr).abs()) ~/ 2;
}
