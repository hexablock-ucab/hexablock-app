import 'package:hexablock_engine/hexablock_engine.dart';

/// Object Mother of levels (AGENTS.md §5).
///
/// Static factories with optional parameters build level headers, catalogs
/// and the topology registry. Every default is valid, so a test changes only
/// the part it is about. When a constructor changes, only this file changes.
abstract final class LevelMother {
  /// A registry with the hexagonal topology, as the composition root makes it.
  static TopologyRegistry topologies() =>
      TopologyRegistry()..register(HexTopology());

  /// The hexagonal topology.
  static ITopology hex() => HexTopology();

  /// A header; by default the first Hexa Fit level.
  static LevelHeader header({
    String? id,
    String gameId = 'hexa-fit',
    int number = 1,
    int version = 1,
    int difficulty = 1,
  }) => LevelHeader(
    id: id ?? '$gameId-${number.toString().padLeft(3, '0')}',
    gameId: gameId,
    number: number,
    version: version,
    difficulty: difficulty,
  );

  /// A catalog of [gameId] with one header per entry of [versions]: the
  /// level number and its version.
  static LevelCatalog catalog(
    Map<int, int> versions, {
    String gameId = 'hexa-fit',
  }) => LevelCatalog(gameId, [
    for (final entry in versions.entries)
      header(gameId: gameId, number: entry.key, version: entry.value),
  ]);

  /// A catalog of [gameId] with exactly [headers].
  static LevelCatalog catalogOf(
    List<LevelHeader> headers, {
    String gameId = 'hexa-fit',
  }) => LevelCatalog(gameId, headers);

  /// The cell `[q, r]` of the hexagonal topology.
  static Coordinate at(int q, int r) => Coordinate([q, r]);

  /// Coordinates from integer pairs.
  static List<Coordinate> cells(List<List<int>> pairs) => [
    for (final p in pairs) Coordinate(p),
  ];

  /// A figure of four cells that two pieces of two cells cover.
  static const List<List<int>> fitFigure = [
    [0, 0],
    [1, 0],
    [2, 0],
    [0, 1],
  ];

  /// Two equal pieces of two cells.
  static const List<List<List<int>>> fitPieces = [
    [
      [0, 0],
      [1, 0],
    ],
    [
      [0, 0],
      [1, 0],
    ],
  ];

  /// A Hexa Fit level; every default is valid.
  static FitLevel fitLevel({
    List<List<int>> figure = fitFigure,
    List<List<List<int>>> pieces = fitPieces,
    int parMoves = 3,
    int parSeconds = 30,
    String topology = 'hex',
    int number = 1,
  }) {
    final builder = FitLevelBuilder(topologies())
        .withHeader(header(number: number))
        .withTopology(topology)
        .withFigure(cells(figure))
        .withPar(parMoves, parSeconds);
    for (final piece in pieces) {
      builder.withPiece(cells(piece));
    }
    return builder.build();
  }

  /// A Hexa Sort level; by default the parameters of `hexa-sort-001`.
  static SortLevel sortLevel({
    int radius = 2,
    int goal = 1,
    int seed = 1001,
    List<TileColor> colors = const [
      TileColor.red,
      TileColor.cyan,
      TileColor.green,
    ],
    int minStackSize = 1,
    int maxStackSize = 4,
    int firstThreshold = 16,
    int secondThreshold = 11,
    String topology = 'hex',
    int number = 1,
  }) =>
      SortLevelBuilder(topologies())
          .withHeader(header(gameId: 'hexa-sort', number: number))
          .withTopology(topology)
          .withBoard(radius)
          .withGoal(goal)
          .withTray(seed, colors, minStackSize, maxStackSize)
          .withThresholds(firstThreshold, secondThreshold)
          .build();
}
