/// A cell content that can merge with another (C-19f, FR-62, MERGE-2,
/// ADR-0010).
///
/// [T] is the content type itself
/// (`NumberTile implements IMergeable<NumberTile>`); the bound that enforces
/// it sits on the consumer, `SlideMergeRule`.
abstract interface class IMergeable<T> {
  /// Whether this content merges with [other] when they collide.
  bool canMergeWith(T other);

  /// The content that this and [other] make when they merge.
  T mergedWith(T other);
}
