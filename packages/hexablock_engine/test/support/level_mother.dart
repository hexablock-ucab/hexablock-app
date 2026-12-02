import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

/// Object Mother of levels (AGENTS.md §5).
///
/// Static factories with optional parameters build Hexa Fit and Hexa Sort
/// levels through the domain's builders (ADR-0006). Every default is valid,
/// so a test changes only the part it is about. When a builder changes, only
/// this file changes.
abstract final class LevelMother {
  /// A registry with the hexagonal topology, as the composition root makes it.
  static TopologyRegistry topologies() =>
      TopologyRegistry()..register(HexTopology());

  /// A coordinate of the hexagonal topology.
  static Coordinate at(int q, int r) => Coordinate([q, r]);

  /// Coordinates from `[q, r]` pairs.
  static List<Coordinate> cells(List<List<int>> pairs) => [
    for (final p in pairs) Coordinate(p),
  ];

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

  /// The figure of the default Fit level: a straight line of three cells and
  /// one more cell above it.
  static const List<List<int>> fitFigure = [
    [0, 0],
    [1, 0],
    [2, 0],
    [0, 1],
  ];

  /// The pieces of the default Fit level, which cover [fitFigure].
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

  /// A Hexa Fit level; every part not given is valid.
  static FitLevel fitLevel({
    List<List<int>> figure = fitFigure,
    List<List<List<int>>> pieces = fitPieces,
    int parMoves = 3,
    int parSeconds = 30,
    String topology = 'hex',
    LevelHeader? header,
  }) {
    final builder = FitLevelBuilder(topologies())
        .withHeader(header ?? LevelMother.header())
        .withTopology(topology)
        .withFigure(cells(figure))
        .withPar(moves: parMoves, seconds: parSeconds);
    for (final piece in pieces) {
      builder.withPiece(cells(piece));
    }
    return builder.build();
  }

  /// A Hexa Sort level; every part not given is valid.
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
  }) => SortLevelBuilder(topologies())
      .withHeader(header(gameId: 'hexa-sort'))
      .withTopology(topology)
      .withBoard(radius)
      .withGoal(goal)
      .withTray(
        seed: seed,
        colors: colors,
        minStackSize: minStackSize,
        maxStackSize: maxStackSize,
      )
      .withThresholds(first: firstThreshold, second: secondThreshold)
      .build();
}

/// A matcher for a refused level whose failed check is [check].
Matcher throwsCheck(String check) =>
    throwsA(isA<InvalidValueError>().having((e) => e.check, 'check', check));
