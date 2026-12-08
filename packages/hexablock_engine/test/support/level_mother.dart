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
}
