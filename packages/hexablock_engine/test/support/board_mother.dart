import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import 'test_tile.dart';

/// Object Mother of boards, their geometry and the rules that act on them
/// (AGENTS.md §5).
///
/// Static factory methods with optional parameters build valid boards in
/// named states with the domain's own builder (ADR-0006). The contents are
/// [TestTile]s, a cell type of no variant (C-23c). When a constructor of the
/// domain changes, only this file changes.
abstract final class BoardMother {
  /// The hexagonal topology, as the composition root registers it.
  static ITopology hex() => HexTopology();

  /// A coordinate of the hexagonal topology.
  static Coordinate at(int q, int r) => Coordinate([q, r]);

  /// A coordinate with any [components], valid in a topology or not.
  static Coordinate raw(List<int> components) => Coordinate(components);

  /// Coordinates from `[q, r]` pairs.
  static List<Coordinate> cells(List<List<int>> pairs) => [
    for (final pair in pairs) Coordinate(pair),
  ];

  /// A hexagonal shape from `[q, r]` pairs.
  static Shape shape(List<List<int>> pairs) =>
      Shape(cells(pairs).toSet(), hex());

  /// A tile of no variant that holds [value].
  static TestTile tile(int value) => TestTile(value);

  /// An empty regular hexagonal board of [radius].
  static Board<TestTile> emptyHex(int radius) =>
      BoardBuilder<TestTile>(hex()).regular(radius).build();

  /// A regular hexagonal board of [radius] with a tile of the given value on
  /// each coordinate of [values].
  static Board<TestTile> hexWith(int radius, Map<Coordinate, int> values) {
    final builder = BoardBuilder<TestTile>(hex()).regular(radius);
    values.forEach((at, value) => builder.withCell(at, TestTile(value)));
    return builder.build();
  }

  /// A hexagonal board of arbitrary cells, given as `[q, r]` pairs.
  static Board<TestTile> figure(List<List<int>> pairs) =>
      BoardBuilder<TestTile>(hex()).cells(cells(pairs)).build();

  /// A full regular board of radius 1 where no two neighbors are equal:
  /// 8 in the center, 2 and 4 alternating around it.
  static Board<TestTile> jammed() => hexWith(1, {
    at(0, 0): 8,
    at(1, 0): 2,
    at(1, -1): 4,
    at(0, -1): 2,
    at(-1, 0): 4,
    at(-1, 1): 2,
    at(0, 1): 4,
  });

  /// The line rule of Hexa Lines over tiles of no variant.
  static LineClearRule<TestTile> lineClearRule() => LineClearRule<TestTile>();

  /// The merge rule of Hexa Merge over tiles of no variant.
  static SlideMergeRule<TestTile> slideMergeRule() =>
      SlideMergeRule<TestTile>();
}

/// A matcher for a refused value whose failed check is [check] and that
/// says what was refused.
Matcher throwsCheck(String check) => throwsA(
  isA<InvalidValueError>()
      .having((e) => e.check, 'check', check)
      .having((e) => e.message, 'message', isNotEmpty),
);
