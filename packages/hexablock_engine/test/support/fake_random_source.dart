import 'package:hexablock_engine/hexablock_engine.dart';

/// A hand-written double of [IRandomSource] (AGENTS.md §5): a 32-bit linear
/// congruential generator, `state' = (state * 1664525 + 1013904223) mod 2^32`.
///
/// It is not the production algorithm (that one is an adapter, ADR-0011);
/// it only gives the engine tests a fixed, immutable sequence.
class FakeRandomSource implements IRandomSource {
  /// A source at [state], masked to 32 bits.
  FakeRandomSource([int state = 0]) : _state = state & _mask;

  static const int _mask = 0xFFFFFFFF;

  final int _state;

  @override
  int get state => _state;

  @override
  Draw<int> next() {
    final value = (_state * 1664525 + 1013904223) & _mask;
    return (value: value, next: FakeRandomSource(value));
  }

  @override
  Draw<int> nextBelow(int bound) {
    if (bound < 1) {
      throw ArgumentError.value(bound, 'bound', 'must be at least 1');
    }
    final draw = next();
    return (value: draw.value % bound, next: draw.next);
  }

  @override
  IRandomSource seeded(int seed) => FakeRandomSource(seed);

  @override
  IRandomSource atState(int state) => FakeRandomSource(state);
}
