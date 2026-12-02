import '../../core/board/tile_color.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/topology.dart';
import '../../core/geometry/topology_registry.dart';
import '../../core/levels/level_header.dart';

part 'sort_level_builder.dart';

/// A Hexa Sort level (FR-50, FR-54, FR-55, SORT-6, SORT-7).
///
/// It holds the board radius, the goal, the tray parameters (every player
/// gets the same stacks from the seed, SORT-6) and the two move thresholds
/// of the stars (SORT-7). Only [SortLevelBuilder] creates it.
class SortLevel {
  SortLevel._({
    required this.header,
    required this.topology,
    required this.radius,
    required this.goal,
    required this.seed,
    required List<TileColor> colors,
    required this.minStackSize,
    required this.maxStackSize,
    required this.firstThreshold,
    required this.secondThreshold,
  }) : colors = List.unmodifiable(colors);

  /// What every level shares.
  final LevelHeader header;

  /// The topology the level file declares.
  final ITopology topology;

  /// The radius of the regular board.
  final int radius;

  /// The blocks of 10 or more tiles to remove to win.
  final int goal;

  /// The seed of the tray generator.
  final int seed;

  /// The colors in play, without repeats.
  final List<TileColor> colors;

  /// The fewest tiles a drawn stack has.
  final int minStackSize;

  /// The most tiles a drawn stack has.
  final int maxStackSize;

  /// Moves at or below this earn the second star.
  final int firstThreshold;

  /// Moves at or below this earn the third star.
  final int secondThreshold;
}
