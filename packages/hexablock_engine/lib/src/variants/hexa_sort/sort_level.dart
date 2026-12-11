import '../../core/board/board.dart';
import '../../core/board/tile_color.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/topology.dart';
import '../../core/geometry/topology_registry.dart';
import '../../core/levels/level_header.dart';
import '../../core/pieces/piece_recipe.dart';
import '../../core/pieces/piece_source.dart';
import '../../core/pieces/seeded_piece_source.dart';
import '../../core/random/random_source.dart';
import 'color_stack.dart';

part 'sort_level_builder.dart';
part 'stack_recipe.dart';

/// A Hexa Sort level (FR-50, FR-54, FR-55, SORT-6, SORT-7).
///
/// An entity: its identity is the id of its header. It protects its own
/// rules: the constructor checks the board, the goal, the tray (S1) and the
/// thresholds (S2) and names the failed check. The colors and sizes of its
/// tray never leave it: [trayFrom] hands out the stacks. Only
/// [SortLevelBuilder], in this library, creates it.
class SortLevel {
  SortLevel._(
    LevelHeader header,
    ITopology topology,
    int radius,
    int goal,
    int seed,
    List<TileColor> colors,
    int minStackSize,
    int maxStackSize,
    int firstThreshold,
    int secondThreshold,
  ) : _header = header,
      _topology = topology,
      _radius = radius,
      _goal = goal,
      _seed = seed,
      _colors = List.unmodifiable(colors),
      _minStackSize = minStackSize,
      _maxStackSize = maxStackSize,
      _firstThreshold = firstThreshold,
      _secondThreshold = secondThreshold {
    if (radius < 1) {
      throw InvalidValueError('board radius $radius is below 1', 'sort-radius');
    }
    if (goal < 1) {
      throw InvalidValueError('goal $goal is below 1', 'sort-goal');
    }
    if (seed < 0 || seed > _largestSeed) {
      throw InvalidValueError(
        'seed $seed is outside 0 .. $_largestSeed',
        'sort-seed',
      );
    }
    if (colors.length < 2 || colors.toSet().length != colors.length) {
      throw InvalidValueError(
        'a Hexa Sort level needs at least 2 colors, none repeated',
        'sort-colors',
      );
    }
    if (minStackSize > maxStackSize) {
      throw InvalidValueError(
        'stack size min $minStackSize is above max $maxStackSize',
        'S1',
      );
    }
    if (minStackSize < 1 || maxStackSize > _largestStack) {
      throw InvalidValueError(
        'stack size $minStackSize .. $maxStackSize is outside 1 .. $_largestStack',
        'S1',
      );
    }
    if (firstThreshold <= secondThreshold) {
      throw InvalidValueError(
        'threshold $firstThreshold must be above threshold $secondThreshold',
        'S2',
      );
    }
    if (secondThreshold < 1) {
      throw InvalidValueError('threshold $secondThreshold is below 1', 'S2');
    }
  }

  static const int _largestSeed = 0xFFFFFFFF;
  static const int _largestStack = 9;

  final LevelHeader _header;
  final ITopology _topology;
  final int _radius;
  final int _goal;
  final int _seed;
  final List<TileColor> _colors;
  final int _minStackSize;
  final int _maxStackSize;
  final int _firstThreshold;
  final int _secondThreshold;

  /// The empty board of the level's radius, in its topology.
  Board<ColorStack> emptyBoard() =>
      BoardBuilder<ColorStack>(_topology).regular(_radius).build();

  /// The tray every player gets (SORT-6, SORT-8): [random] seeded with the
  /// level's own seed, drawing stacks of its colors and sizes.
  IPieceSource<ColorStack> trayFrom(IRandomSource random) => SeededPieceSource(
    random.seeded(_seed),
    StackRecipe._(_colors, _minStackSize, _maxStackSize),
  );

  /// The blocks to remove to win the level (FR-54).
  int get goal => _goal;

  /// The most moves that still earn [stars] (SORT-7): the second threshold
  /// for three, the first for two; null for one star, which has no limit.
  int? movesFor(int stars) => switch (stars) {
    3 => _secondThreshold,
    2 => _firstThreshold,
    _ => null,
  };

  /// Whether [goals] removed blocks win the level (FR-54).
  bool isGoalMet(int goals) => goals >= _goal;

  /// The stars of a won level (SORT-7): one, plus one for each threshold the
  /// [moves] are within.
  int starsFor(int moves) =>
      1 +
      (moves <= _firstThreshold ? 1 : 0) +
      (moves <= _secondThreshold ? 1 : 0);

  @override
  bool operator ==(Object other) =>
      other is SortLevel && other._header.id == _header.id;

  @override
  int get hashCode => _header.id.hashCode;
}
