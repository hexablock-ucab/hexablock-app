/// One piece and the source that gives the pieces after it (C-19d).
typedef PieceDraw<TPiece> = ({TPiece piece, IPieceSource<TPiece> rest});

/// Where pieces come from: a seeded random source or a fixed list per level
/// (assignment §3.1; C-19d, NFR-04, FR-31, FR-40, FR-51, FR-63, FR-16).
///
/// Immutable. [next] may be called only while [isExhausted] is false. The
/// [cursor] is the position of the source, and [restoredAt] rebuilds the
/// source at a saved position, so states hold this abstraction and codecs
/// and snapshots save it without a cast (MD-07).
abstract interface class IPieceSource<TPiece> {
  /// The position of the source: the generator state or the index of the
  /// next piece.
  int get cursor;

  /// Whether no piece is left.
  bool get isExhausted;

  /// The next piece and the source after it; only while not [isExhausted].
  PieceDraw<TPiece> next();

  /// This source at the saved [cursor].
  IPieceSource<TPiece> restoredAt(int cursor);
}
