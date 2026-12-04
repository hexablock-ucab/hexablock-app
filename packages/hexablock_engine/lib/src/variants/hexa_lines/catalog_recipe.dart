import '../../core/errors/invalid_value_error.dart';
import '../../core/pieces/piece_recipe.dart';
import '../../core/random/random_source.dart';
import 'lines_piece.dart';

/// Draws one catalog entry uniformly (GoF Strategy: concrete strategy;
/// FR-31, LINES-5, LINES-6, NFR-05).
///
/// The catalog is configuration: adding a piece shape adds an entry rather
/// than a class (NFR-01).
class CatalogRecipe implements IPieceRecipe<LinesPiece> {
  /// A recipe over [catalog]; refuses an empty catalog (check
  /// `catalog-empty`).
  CatalogRecipe(List<LinesPiece> catalog)
    : _catalog = List.unmodifiable(catalog) {
    if (_catalog.isEmpty) {
      throw InvalidValueError(
        'a Hexa Lines catalog needs at least one piece',
        'catalog-empty',
      );
    }
  }

  final List<LinesPiece> _catalog;

  @override
  Draw<LinesPiece> draw(IRandomSource random) {
    final choice = random.nextBelow(_catalog.length);
    return (value: _catalog[choice.value], next: choice.next);
  }
}
