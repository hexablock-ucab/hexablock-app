import '../errors/invalid_value_error.dart';
import 'piece_source.dart';

/// A piece source over a fixed list, delivered in order (FR-40, C-19d).
///
/// [cursor] is the index of the next piece, and [isExhausted] tells when
/// none is left.
class FixedPieceSource<TPiece> implements IPieceSource<TPiece> {
  /// A source at the first of [pieces]; at least one piece (check
  /// `pieces-empty`).
  FixedPieceSource(List<TPiece> pieces) : this._at(pieces, 0);

  // Checks 0 <= position <= number of pieces (check `piece-cursor`).
  FixedPieceSource._at(List<TPiece> pieces, int position)
    : _pieces = List.unmodifiable(pieces),
      _position = position {
    if (_pieces.isEmpty) {
      throw InvalidValueError(
        'a fixed source needs at least one piece',
        'pieces-empty',
      );
    }
    if (position < 0 || position > _pieces.length) {
      throw InvalidValueError(
        'cursor $position is outside 0 .. ${_pieces.length}',
        'piece-cursor',
      );
    }
  }

  final List<TPiece> _pieces;
  final int _position;

  @override
  int get cursor => _position;

  @override
  bool get isExhausted => _position == _pieces.length;

  @override
  PieceDraw<TPiece> next() {
    if (isExhausted) {
      throw StateError('the fixed source has no piece left');
    }
    return (
      piece: _pieces[_position],
      rest: FixedPieceSource._at(_pieces, _position + 1),
    );
  }

  @override
  IPieceSource<TPiece> restoredAt(int cursor) =>
      FixedPieceSource._at(_pieces, cursor);
}
