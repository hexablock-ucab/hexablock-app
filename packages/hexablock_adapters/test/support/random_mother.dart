import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Object Mother of random sources (AGENTS.md §5).
///
/// Static factory methods build `Mulberry32` sources in named states, so a
/// changed constructor changes this file only.
abstract final class RandomMother {
  /// A source started from [seed], as a factory gets it from the one
  /// instance the composition root creates.
  static IRandomSource seeded([int seed = 0]) => Mulberry32(0).seeded(seed);

  /// The source of the level `hexa-sort-001` of the API schema examples.
  static IRandomSource hexaSort001() => seeded(1001);

  /// A source at a saved [state].
  static IRandomSource atState(int state) => Mulberry32(state);
}
