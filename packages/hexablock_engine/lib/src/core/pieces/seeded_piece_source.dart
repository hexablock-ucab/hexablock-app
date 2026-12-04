import '../random/random_source.dart';
import 'piece_recipe.dart';
import 'piece_source.dart';

/// A piece source driven by a random source and a recipe (GoF Strategy:
/// context; NFR-05, SORT-6, FR-31, FR-63, FR-16).
///
/// The same seed and recipe give the same pieces; it is never exhausted.
/// [cursor] is the generator state, and [restoredAt] asks the random source
/// for a copy at that state.
class SeededPieceSource<TPiece> implements IPieceSource<TPiece> {
  /// A source that draws from [random] with [recipe].
  SeededPieceSource(this._random, this._recipe);

  final IRandomSource _random;
  final IPieceRecipe<TPiece> _recipe;

  @override
  int get cursor => _random.state;

  @override
  bool get isExhausted => false;

  @override
  PieceDraw<TPiece> next() {
    final draw = _recipe.draw(_random);
    return (piece: draw.value, rest: SeededPieceSource(draw.next, _recipe));
  }

  @override
  IPieceSource<TPiece> restoredAt(int cursor) =>
      SeededPieceSource(_random.atState(cursor), _recipe);
}
