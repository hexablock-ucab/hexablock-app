part of 'fit_level.dart';

/// Builds a valid [FitLevel] (Builder, ADR-0006).
///
/// `build` refuses an invalid level with an [InvalidValueError] that names
/// the check of the level format: the topology must be registered
/// (`board.topology`), every cell valid in it (L2), the figure connected and
/// without holes (F1), each piece connected (F2), the pieces' area equal to
/// the figure's (F3) and the move par at least the number of pieces (F4).
/// The optional solution (F5) is checked by a test over the bundled levels.
class FitLevelBuilder {
  /// Creates a builder that resolves topologies in [topologies].
  FitLevelBuilder(this._topologies);

  final TopologyRegistry _topologies;
  String? _topologyId;
  LevelHeader? _header;
  final Set<Coordinate> _figure = {};
  final List<Set<Coordinate>> _pieceCells = [];
  int? _parMoves;
  int? _parSeconds;

  /// Sets what every level shares.
  FitLevelBuilder withHeader(LevelHeader header) {
    _header = header;
    return this;
  }

  /// Sets the id of the topology the level declares.
  FitLevelBuilder withTopology(String id) {
    _topologyId = id;
    return this;
  }

  /// Sets the cells to cover.
  FitLevelBuilder withFigure(Iterable<Coordinate> cells) {
    _figure
      ..clear()
      ..addAll(cells);
    return this;
  }

  /// Adds a piece, its cells relative to the point it turns around.
  FitLevelBuilder withPiece(Iterable<Coordinate> cells) {
    _pieceCells.add(cells.toSet());
    return this;
  }

  /// Sets the move and time pars of FIT-3.
  FitLevelBuilder withPar({required int moves, required int seconds}) {
    _parMoves = moves;
    _parSeconds = seconds;
    return this;
  }

  /// The checked level.
  FitLevel build() {
    final header =
        _header ??
        (throw const InvalidValueError('a Hexa Fit level needs a header'));
    final topologyId =
        _topologyId ??
        (throw const InvalidValueError('a level needs a topology'));
    final topology = _topologies.resolve(topologyId);
    final parMoves =
        _parMoves ??
        (throw const InvalidValueError('a Hexa Fit level needs a par'));
    final parSeconds = _parSeconds!;

    for (final cell in [
      ..._figure,
      for (final piece in _pieceCells) ...piece,
    ]) {
      if (!topology.isValid(cell)) {
        throw InvalidValueError('$cell is not valid in "${topology.id}"', 'L2');
      }
    }
    if (!Shape.isConnected(_figure, topology) || _hasHoles(_figure, topology)) {
      throw const InvalidValueError(
        'the figure must be connected and have no holes',
        'F1',
      );
    }
    if (_pieceCells.isEmpty) {
      throw const InvalidValueError('a Hexa Fit level needs a piece', 'F3');
    }
    for (final (index, cells) in _pieceCells.indexed) {
      if (!Shape.isConnected(cells, topology)) {
        throw InvalidValueError('piece $index is not connected', 'F2');
      }
    }
    final area = _pieceCells.fold<int>(0, (sum, cells) => sum + cells.length);
    if (area != _figure.length) {
      throw InvalidValueError(
        'the pieces cover $area cells and the figure has ${_figure.length}',
        'F3',
      );
    }
    if (parMoves < _pieceCells.length) {
      throw InvalidValueError(
        'par moves $parMoves is below the ${_pieceCells.length} pieces',
        'F4',
      );
    }
    if (parMoves < 1 || parSeconds < 1) {
      throw InvalidValueError(
        'pars must be at least 1 (moves $parMoves, seconds $parSeconds)',
      );
    }

    return FitLevel._(
      header: header,
      topology: topology,
      figure: _figure,
      pieces: [
        for (final (index, cells) in _pieceCells.indexed)
          FitPiece(id: index, shape: Shape(cells, topology)),
      ],
      parMoves: parMoves,
      parSeconds: parSeconds,
    );
  }

  /// Whether an empty cell is closed in by [figure]: the cells around the
  /// figure are flooded from far away, and any outside cell left dry is a hole.
  static bool _hasHoles(Set<Coordinate> figure, ITopology topology) {
    final reach = figure.length + 1;
    final distance = <Coordinate, int>{for (final cell in figure) cell: 0};
    var frontier = figure.toList();
    for (var step = 1; step <= reach; step++) {
      final next = <Coordinate>[];
      for (final cell in frontier) {
        for (final neighbor in topology.neighborsOf(cell)) {
          if (!distance.containsKey(neighbor)) {
            distance[neighbor] = step;
            next.add(neighbor);
          }
        }
      }
      frontier = next;
    }
    final outside = {
      for (final e in distance.entries)
        if (e.value > 0) e.key,
    };
    final dry = Set<Coordinate>.of(outside);
    final pending = [
      for (final e in distance.entries)
        if (e.value == reach) e.key,
    ];
    dry.removeAll(pending);
    while (pending.isNotEmpty) {
      for (final neighbor in topology.neighborsOf(pending.removeLast())) {
        if (dry.remove(neighbor)) {
          pending.add(neighbor);
        }
      }
    }
    return dry.isNotEmpty;
  }
}
