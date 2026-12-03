import 'package:hexablock_engine/hexablock_engine.dart';

/// The Mulberry32 generator: the implementation of [IRandomSource], a
/// technical detail kept out of the domain (ADR-0011, assignment §3.2).
///
/// Its state is one 32-bit word, and every operation is masked to 32 bits
/// because Dart integers are 64-bit. The sequence is fixed by the shared
/// test vector of `docs/domain-model.md` §9 (MD-10). The composition root
/// creates one; [seeded] and [atState] answer new sources of the same
/// algorithm.
// Adapted from: Mulberry32, Tommy Ettinger, https://gist.github.com/tommyettinger/46a874533244883189143505d203312c
final class Mulberry32 implements IRandomSource {
  /// A source at [state]; refuses a state outside `0 .. 2^32 - 1`.
  Mulberry32(int state) : _state = state {
    if (state < 0 || state > _mask32) {
      throw InvalidValueError(
        'The random state must be in 0..4294967295, got $state.',
        'random-state',
      );
    }
  }

  static const int _mask32 = 0xFFFFFFFF;
  static const int _range = 0x100000000;
  static const int _increment = 0x6D2B79F5;

  final int _state;

  @override
  int get state => _state;

  @override
  Draw<int> next() {
    final advanced = (_state + _increment) & _mask32;
    var t = advanced;
    t = _imul32(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul32(t ^ (t >>> 7), t | 61)) & _mask32;
    return (value: (t ^ (t >>> 14)) & _mask32, next: Mulberry32(advanced));
  }

  @override
  Draw<int> nextBelow(int bound) {
    if (bound < 1 || bound > _range) {
      throw ArgumentError.value(bound, 'bound', 'must be in 1..2^32');
    }
    // Values at or above `limit` would make the low remainders more likely.
    final limit = (_range ~/ bound) * bound;
    var draw = next();
    while (draw.value >= limit) {
      draw = draw.next.next();
    }
    return (value: draw.value % bound, next: draw.next);
  }

  @override
  IRandomSource seeded(int seed) => Mulberry32(seed);

  @override
  IRandomSource atState(int state) => Mulberry32(state);

  /// The low 32 bits of `a * b`, like JavaScript's `Math.imul`, computed in
  /// 16-bit halves so no partial product leaves the exact integer range
  /// (also on the web, where integers are doubles).
  static int _imul32(int a, int b) {
    final low = (a & _mask32) * (b & 0xFFFF);
    final high = ((a & _mask32) * ((b >>> 16) & 0xFFFF)) & 0xFFFF;
    return (low + (high << 16)) & _mask32;
  }
}
