import 'package:hexablock_application/hexablock_application.dart';

/// A board of [radius] holding [tiles], to show a game before it starts.
BoardView sampleBoard(
  int radius,
  Map<(int, int), List<String>> tiles, {
  String Function(List<String> tiles)? label,
}) => BoardView([
  for (var r = -radius; r <= radius; r++)
    for (var q = -radius; q <= radius; q++)
      if ((q + r).abs() <= radius)
        CellView(
          [q, r],
          tiles[(q, r)] ?? const [],
          tiles[(q, r)] == null || label == null ? '' : label(tiles[(q, r)]!),
          const [],
        ),
]);
