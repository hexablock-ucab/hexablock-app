import 'package:hexablock_engine/hexablock_engine.dart';

import 'fake_random_source.dart';
import 'level_mother.dart';

/// Object Mother of Hexa Sort (AGENTS.md §5).
///
/// Static factories with optional parameters build valid Sort objects in
/// named states with the domain's own builders (ADR-0006). Stacks are
/// written as letters, bottom first: `r` red, `o` orange, `y` yellow, `g`
/// green, `c` cyan, `v` violet. `stack('crr')` is cyan under two reds. When
/// a constructor of the domain changes, only this file and [SortTestApi]
/// change.
abstract final class SortMother {
  static const Map<String, TileColor> _colors = {
    'r': TileColor.red,
    'o': TileColor.orange,
    'y': TileColor.yellow,
    'g': TileColor.green,
    'c': TileColor.cyan,
    'v': TileColor.violet,
  };

  /// The cell `(q, r)` of the hexagonal topology.
  static Coordinate at(int q, int r) => LevelMother.at(q, r);

  /// The color of a [letter].
  static TileColor color(String letter) => _colors[letter]!;

  /// A stack from its letters, bottom first; `stack('')` is refused.
  static ColorStack stack(String letters) =>
      ColorStack([for (final letter in letters.split('')) color(letter)]);

  /// A top block of [size] tiles of the color of [letter].
  static TopBlock block(String letter, int size) =>
      TopBlock(color(letter), size);

  /// The letters of [stack], bottom first.
  static String lettersOf(ColorStack stack) => [
    for (final color in stack.tiles)
      _colors.entries.firstWhere((e) => e.value == color).key,
  ].join();

  /// A hexagonal board of [radius] with [stacks] on it, keyed by `(q, r)`.
  static Board<ColorStack> board(
    Map<(int, int), String> stacks, {
    int radius = 2,
  }) {
    final builder = BoardBuilder<ColorStack>(HexTopology()).regular(radius);
    for (final MapEntry(key: (q, r), value: letters) in stacks.entries) {
      builder.withCell(at(q, r), stack(letters));
    }
    return builder.build();
  }

  /// What [board] holds, as letters keyed by `(q, r)`.
  static Map<(int, int), String> contents(Board<ColorStack> board) => {
    for (final MapEntry(key: at, value: stack) in board.occupied.entries)
      (at.component(0), at.component(1)): lettersOf(stack),
  };

  /// A Hexa Sort level; by default the parameters of `hexa-sort-001`.
  static SortLevel level({
    int radius = 2,
    int goal = 1,
    int seed = 1001,
    int minStackSize = 1,
    int maxStackSize = 4,
    int firstThreshold = 16,
    int secondThreshold = 11,
    int number = 1,
  }) => LevelMother.sortLevel(
    radius: radius,
    goal: goal,
    seed: seed,
    minStackSize: minStackSize,
    maxStackSize: maxStackSize,
    firstThreshold: firstThreshold,
    secondThreshold: secondThreshold,
    number: number,
  );

  /// A level of the colors of [letters]; a repeated color is refused.
  static SortLevel levelOfColors(String letters) => LevelMother.sortLevel(
    colors: [for (final letter in letters.split('')) color(letter)],
  );

  /// The level builder with no part given; building it is refused.
  static SortLevel levelWithoutParts() =>
      SortLevelBuilder(LevelMother.topologies()).build();

  /// The tray [level] gives a player whose random source is at [seed].
  static IPieceSource<ColorStack> trayOf(SortLevel level, {int seed = 0}) =>
      level.trayFrom(FakeRandomSource(seed));

  /// The factory of a game of [level], with a fake random source.
  static HexaSortFactory factory(SortLevel level) => HexaSortFactory(
    level,
    FakeRandomSource(),
    const SortScoringPolicy(),
    const CascadeTransferRule(),
  );

  /// A game on a board of [radius] holding [stacks]. The tray of three
  /// stacks offers [offered] in slot 0 and [alsoOffered] in slots 1 and 2;
  /// once the three are used, it offers the stacks of [next], in order.
  static SortState state(
    Map<(int, int), String> stacks, {
    String offered = 'v',
    List<String> alsoOffered = const ['v', 'v'],
    List<String> next = const ['v', 'v', 'v'],
    int radius = 2,
  }) => SortState.start(
    board(stacks, radius: radius),
    FixedPieceSource([
      stack(offered),
      for (final s in alsoOffered) stack(s),
      for (final s in next) stack(s),
    ]),
  );

  /// A tray whose slots hold the stacks of [letters]; null is an empty slot.
  static Tray<ColorStack> tray(List<String?> letters) =>
      Tray([for (final s in letters) s == null ? null : stack(s)]);

  /// What [tray] offers, as letters keyed by slot.
  static Map<int, String> offeredIn(Map<int, ColorStack> offered) => {
    for (final MapEntry(key: slot, value: stack) in offered.entries)
      slot: lettersOf(stack),
  };

  /// What a finished game measured: its [end], [score] and [moves].
  static GameOutcome outcome(GameEnd end, {int score = 0, int moves = 1}) =>
      GameOutcome(end, {'score': score, 'moves': moves});

  /// A saved result of [stars] and [moves], reached on [day] of December
  /// 2026, in UTC.
  static GameResult result({
    required int stars,
    required int moves,
    int day = 1,
  }) => (
    stats: {'stars': stars, 'moves': moves, 'score': 0},
    achievedAt: DateTime.utc(2026, 12, day),
  );
}
