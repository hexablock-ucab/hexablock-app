import '../random/random_source.dart';

/// How a variant turns random numbers into one piece (GoF Strategy; C-06,
/// NFR-04, SORT-6).
abstract interface class IPieceRecipe<TPiece> {
  /// One piece drawn from [random] and the source after the draw.
  Draw<TPiece> draw(IRandomSource random);
}
