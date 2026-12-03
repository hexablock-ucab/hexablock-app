part of 'sort_level.dart';

/// Builds a [SortLevel] from the raw parts of a level file (ADR-0006).
///
/// It resolves the topology the level declares (check `board.topology`) and
/// calls the level's constructor, which checks S1 and S2.
class SortLevelBuilder {
  /// A builder that resolves topologies in [topologies].
  SortLevelBuilder(TopologyRegistry topologies) : _topologies = topologies;

  final TopologyRegistry _topologies;
  String? _topologyId;
  LevelHeader? _header;
  int? _radius;
  int? _goal;
  int? _seed;
  List<TileColor> _colors = const [];
  int? _minStackSize;
  int? _maxStackSize;
  int? _firstThreshold;
  int? _secondThreshold;

  /// The level's header.
  SortLevelBuilder withHeader(LevelHeader header) {
    _header = header;
    return this;
  }

  /// The id of the topology the level file declares.
  SortLevelBuilder withTopology(String id) {
    _topologyId = id;
    return this;
  }

  /// The radius of the regular board.
  SortLevelBuilder withBoard(int radius) {
    _radius = radius;
    return this;
  }

  /// The blocks to remove to win.
  SortLevelBuilder withGoal(int goal) {
    _goal = goal;
    return this;
  }

  /// The tray generator's parameters (SORT-6, SORT-8).
  SortLevelBuilder withTray(
    int seed,
    List<TileColor> colors,
    int minStackSize,
    int maxStackSize,
  ) {
    _seed = seed;
    _colors = List.of(colors);
    _minStackSize = minStackSize;
    _maxStackSize = maxStackSize;
    return this;
  }

  /// The two move thresholds of the stars (SORT-7).
  SortLevelBuilder withThresholds(int first, int second) {
    _firstThreshold = first;
    _secondThreshold = second;
    return this;
  }

  /// The checked level.
  SortLevel build() {
    final header = _header;
    final topologyId = _topologyId;
    final radius = _radius;
    final goal = _goal;
    final seed = _seed;
    final minStackSize = _minStackSize;
    final maxStackSize = _maxStackSize;
    final firstThreshold = _firstThreshold;
    final secondThreshold = _secondThreshold;
    if (header == null ||
        topologyId == null ||
        radius == null ||
        goal == null ||
        seed == null ||
        minStackSize == null ||
        maxStackSize == null ||
        firstThreshold == null ||
        secondThreshold == null) {
      throw InvalidValueError(
        'a Hexa Sort level needs a header, a topology, a board, a goal, '
            'a tray and thresholds',
        'level-incomplete',
      );
    }
    return SortLevel._(
      header,
      _topologies.resolve(topologyId),
      radius,
      goal,
      seed,
      _colors,
      minStackSize,
      maxStackSize,
      firstThreshold,
      secondThreshold,
    );
  }
}
