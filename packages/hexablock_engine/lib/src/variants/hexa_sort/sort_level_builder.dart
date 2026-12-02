part of 'sort_level.dart';

/// Builds a valid [SortLevel] (Builder, ADR-0006).
///
/// `build` refuses an invalid level with an [InvalidValueError] that names
/// the check of the level format: the topology must be registered
/// (`board.topology`), the stack size range in order (S1) and the first
/// threshold above the second (S2).
class SortLevelBuilder {
  /// Creates a builder that resolves topologies in [topologies].
  SortLevelBuilder(this._topologies);

  static const int _maxSeed = 0xFFFFFFFF;
  static const int _largestStack = 9;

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

  /// Sets what every level shares.
  SortLevelBuilder withHeader(LevelHeader header) {
    _header = header;
    return this;
  }

  /// Sets the id of the topology the level declares.
  SortLevelBuilder withTopology(String id) {
    _topologyId = id;
    return this;
  }

  /// Sets the radius of the regular board.
  SortLevelBuilder withBoard(int radius) {
    _radius = radius;
    return this;
  }

  /// Sets the number of blocks to remove to win.
  SortLevelBuilder withGoal(int goal) {
    _goal = goal;
    return this;
  }

  /// Sets the parameters of the tray generator (SORT-6, SORT-8).
  SortLevelBuilder withTray({
    required int seed,
    required List<TileColor> colors,
    required int minStackSize,
    required int maxStackSize,
  }) {
    _seed = seed;
    _colors = List.of(colors);
    _minStackSize = minStackSize;
    _maxStackSize = maxStackSize;
    return this;
  }

  /// Sets the two move thresholds of the stars, the larger first (SORT-7).
  SortLevelBuilder withThresholds({required int first, required int second}) {
    _firstThreshold = first;
    _secondThreshold = second;
    return this;
  }

  /// The checked level.
  SortLevel build() {
    final header =
        _header ??
        (throw const InvalidValueError('a Hexa Sort level needs a header'));
    final topologyId =
        _topologyId ??
        (throw const InvalidValueError('a level needs a topology'));
    final topology = _topologies.resolve(topologyId);
    final radius =
        _radius ??
        (throw const InvalidValueError('a Hexa Sort level needs a board'));
    final goal =
        _goal ??
        (throw const InvalidValueError('a Hexa Sort level needs a goal'));
    final seed =
        _seed ??
        (throw const InvalidValueError('a Hexa Sort level needs a tray'));
    final minSize = _minStackSize!;
    final maxSize = _maxStackSize!;
    final first =
        _firstThreshold ??
        (throw const InvalidValueError('a Hexa Sort level needs thresholds'));
    final second = _secondThreshold!;

    if (radius < 1) {
      throw InvalidValueError('board radius $radius is below 1');
    }
    if (goal < 1) {
      throw InvalidValueError('goal $goal is below 1');
    }
    if (seed < 0 || seed > _maxSeed) {
      throw InvalidValueError('seed $seed is outside 0 to 2^32 - 1');
    }
    if (_colors.length < 2) {
      throw const InvalidValueError(
        'a Hexa Sort level needs at least 2 colors',
      );
    }
    if (_colors.toSet().length != _colors.length) {
      throw const InvalidValueError(
        'the colors of a Hexa Sort level must not repeat',
      );
    }
    if (minSize > maxSize) {
      throw InvalidValueError(
        'stack size min $minSize is above max $maxSize',
        'S1',
      );
    }
    if (minSize < 1 || maxSize > _largestStack) {
      throw InvalidValueError(
        'stack size $minSize to $maxSize is outside 1 to $_largestStack',
      );
    }
    if (first <= second) {
      throw InvalidValueError(
        'threshold $first must be above threshold $second',
        'S2',
      );
    }
    if (second < 1) {
      throw InvalidValueError('threshold $second is below 1');
    }

    return SortLevel._(
      header: header,
      topology: topology,
      radius: radius,
      goal: goal,
      seed: seed,
      colors: _colors,
      minStackSize: minSize,
      maxStackSize: maxSize,
      firstThreshold: first,
      secondThreshold: second,
    );
  }
}
