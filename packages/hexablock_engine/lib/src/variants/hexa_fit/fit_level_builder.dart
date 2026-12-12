part of 'fit_level.dart';

/// Builds a [FitLevel] from the raw parts of a level file (ADR-0006).
///
/// It resolves the topology the level declares (check `board.topology`),
/// refuses a cell that is not valid in it (L2), builds the figure and each
/// piece as a [Shape] (a disconnected figure is F1, a disconnected piece F2)
/// and gives each piece its index as id. [FitLevel] checks the rest.
class FitLevelBuilder {
  /// A builder that resolves topologies in [topologies].
  FitLevelBuilder(TopologyRegistry topologies) : _topologies = topologies;

  final TopologyRegistry _topologies;
  String? _topologyId;
  LevelHeader? _header;
  Set<Coordinate> _figure = {};
  final List<Set<Coordinate>> _pieceCells = [];
  int? _parMoves;
  int? _parSeconds;

  /// The level's header.
  FitLevelBuilder withHeader(LevelHeader header) {
    _header = header;
    return this;
  }

  /// The id of the topology the level file declares.
  FitLevelBuilder withTopology(String id) {
    _topologyId = id;
    return this;
  }

  /// The cells of the figure to cover.
  FitLevelBuilder withFigure(Iterable<Coordinate> cells) {
    _figure = cells.toSet();
    return this;
  }

  /// One more piece, in the order of the file.
  FitLevelBuilder withPiece(Iterable<Coordinate> cells) {
    _pieceCells.add(cells.toSet());
    return this;
  }

  /// The pars of FIT-3: [moves] and whole [seconds].
  FitLevelBuilder withPar(int moves, int seconds) {
    _parMoves = moves;
    _parSeconds = seconds;
    return this;
  }

  /// The checked level.
  FitLevel build() {
    final header = _header;
    final topologyId = _topologyId;
    final parMoves = _parMoves;
    final parSeconds = _parSeconds;
    if (header == null ||
        topologyId == null ||
        parMoves == null ||
        parSeconds == null) {
      throw InvalidValueError(
        'a Hexa Fit level needs a header, a topology and a par',
        'level-incomplete',
      );
    }
    final topology = _topologies.resolve(topologyId);
    for (final cell in [
      ..._figure,
      for (final cells in _pieceCells) ...cells,
    ]) {
      if (!topology.isValid(cell)) {
        throw InvalidValueError('$cell is not valid in "${topology.id}"', 'L2');
      }
    }
    final figure = _shape(_figure, topology, 'F1', 'the figure');
    final pieces = [
      for (final (index, cells) in _pieceCells.indexed)
        FitPiece(index, _shape(cells, topology, 'F2', 'piece $index')),
    ];
    return FitLevel._(header, topology, figure, pieces, parMoves, parSeconds);
  }

  static Shape _shape(
    Set<Coordinate> cells,
    ITopology topology,
    String check,
    String what,
  ) {
    try {
      return Shape(cells, topology);
    } on InvalidValueError catch (refusal) {
      throw InvalidValueError('$what: ${refusal.message}', check);
    }
  }
}
