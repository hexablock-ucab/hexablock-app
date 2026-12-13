import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_mother.dart';
import 'fake_random_source.dart';

/// Object Mother of Hexa Merge domain objects (AGENTS.md §5).
///
/// Builds valid tiles, spawns, boards, states, rules and factories with
/// optional parameters so tests speak only in the language of the game.
abstract final class MergeMother {
  /// A [NumberTile] of [value].
  static NumberTile tile(int value) => NumberTile(value);

  /// A [TileSpawn] of [value] and [slotDraw].
  static TileSpawn spawn({int value = 2, int slotDraw = 0}) =>
      TileSpawn(NumberTile(value), slotDraw);

  /// A [TileSpawnRecipe] with [fourPerHundred] odds of spawning a 4.
  static TileSpawnRecipe recipe([int fourPerHundred = 10]) =>
      TileSpawnRecipe(fourPerHundred);

  /// A seeded spawn source from [seed] and [fourPerHundred].
  static IPieceSource<TileSpawn> seededSource({
    int seed = 7,
    int fourPerHundred = 10,
  }) => SeededPieceSource(FakeRandomSource(seed), recipe(fourPerHundred));

  /// A fixed spawn source delivering [spawns] in order.
  static IPieceSource<TileSpawn> fixedSource(List<TileSpawn> spawns) =>
      FixedPieceSource(spawns);

  /// A regular hexagonal board of [radius] with [occupied] tile values.
  static Board<NumberTile> board({
    int radius = 2,
    Map<(int, int), int> occupied = const {},
  }) {
    final builder = BoardBuilder<NumberTile>(BoardMother.hex()).regular(radius);
    occupied.forEach(
      (pos, value) =>
          builder.withCell(BoardMother.at(pos.$1, pos.$2), NumberTile(value)),
    );
    return builder.build();
  }

  /// A [MergeState] built directly with its constructor for invariant tests,
  /// exact board setups and saved-game restoration.
  static MergeState rawState({
    Board<NumberTile>? onBoard,
    int score = 0,
    IPieceSource<TileSpawn>? source,
    int target = 2048,
    bool targetReached = false,
    Map<Coordinate, NumberTile> mergedLastMove = const {},
  }) => MergeState(
    onBoard ?? board(),
    score,
    source ?? seededSource(),
    NumberTile(target),
    targetReached,
    mergedLastMove,
  );

  /// Standard [MergeScoringPolicy].
  static MergeScoringPolicy scoring() => const MergeScoringPolicy();

  /// Standard [HexaMergeRules].
  static HexaMergeRules rules({IScoringPolicy<MergeState>? scoringPolicy}) =>
      HexaMergeRules(scoringPolicy ?? scoring(), SlideMergeRule<NumberTile>());

  /// A [HexaMergeFactory] configured with optional overrides.
  static HexaMergeFactory factory({
    int seed = 7,
    int radius = 2,
    int? target,
    int fourPerHundred = 10,
  }) => HexaMergeFactory(
    seed,
    FakeRandomSource(),
    BoardMother.hex(),
    radius,
    scoring(),
    SlideMergeRule<NumberTile>(),
    target: target != null ? NumberTile(target) : null,
    fourPerHundred: fourPerHundred,
  );
}
