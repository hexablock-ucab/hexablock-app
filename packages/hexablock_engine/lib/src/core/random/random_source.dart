/// One draw: the value and the source that gives the next one.
///
/// The source is immutable, so a state that holds it can be saved and
/// replayed (NFR-05).
typedef Draw<T> = ({T value, IRandomSource next});

/// The domain's abstraction of an immutable pseudo-random generator (DIP,
/// assignment §3.2; output port, ADR-0011).
///
/// Each draw returns the value and the next source. [state] is a 32-bit
/// integer, because the level format fixes the algorithm (docs/domain-model.md
/// §9, MD-10). [seeded] and [atState] answer a source of the same algorithm,
/// so factories and codecs get sources from the one instance the composition
/// root injects without naming the algorithm. The implementation lives in
/// `hexablock_adapters`.
abstract interface class IRandomSource {
  /// The generator state, a 32-bit unsigned integer.
  int get state;

  /// The next 32-bit unsigned value and the source after it.
  Draw<int> next();

  /// A value in `0 .. bound - 1`, without bias, and the source after it.
  Draw<int> nextBelow(int bound);

  /// A source of the same algorithm started from [seed].
  IRandomSource seeded(int seed);

  /// A source of the same algorithm at a saved [state].
  IRandomSource atState(int state);
}
