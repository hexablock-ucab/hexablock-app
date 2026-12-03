import 'package:hexablock_engine/hexablock_engine.dart';

import 'fake_random_source.dart';
import 'level_mother.dart';

/// Object Mother of Hexa Sort (AGENTS.md §5).
///
/// Stacks are written as letters, bottom first: `r` red, `o` orange, `y`
/// yellow, `g` green, `c` cyan, `v` violet. `stack('crr')` is cyan under two
/// reds.
abstract final class SortMother {
  static const Map<String, TileColor> _colors = {
    'r': TileColor.red,
    'o': TileColor.orange,
    'y': TileColor.yellow,
    'g': TileColor.green,
    'c': TileColor.cyan,
    'v': TileColor.violet,
  };

  /// A stack from its letters, bottom first.
  static ColorStack stack(String letters) =>
      ColorStack([for (final l in letters.split('')) _colors[l]!]);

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
      builder.withCell(LevelMother.at(q, r), stack(letters));
    }
    return builder.build();
  }

  /// What the board holds, as letters keyed by `(q, r)`.
  static Map<(int, int), String> contents(Board<ColorStack> board) => {
    for (final MapEntry(key: at, value: stack) in board.occupied.entries)
      (at.component(0), at.component(1)): lettersOf(stack),
  };

  /// A game of a level of [radius] and [goal], with the tray of the default
  /// level drawn from a fake source.
  static HexaSortEngine game({int radius = 2, int goal = 1}) {
    final level = LevelMother.sortLevel(radius: radius, goal: goal);
    final assembled = const GameAssembler().newGame(
      HexaSortFactory(level, FakeRandomSource()),
    );
    return assembled.engine;
  }

  /// The rules of a level of [goal], over the real cascade and scoring.
  static HexaSortRules rules({int goal = 1}) => HexaSortRules(
    LevelMother.sortLevel(goal: goal),
    const CascadeTransferRule(),
    const SortScoringPolicy(),
  );
}
