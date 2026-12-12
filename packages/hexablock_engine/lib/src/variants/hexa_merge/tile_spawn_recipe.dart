import '../../core/errors/invalid_value_error.dart';
import '../../core/pieces/piece_recipe.dart';
import '../../core/random/random_source.dart';
import 'number_tile.dart';
import 'tile_spawn.dart';

/// Draws one [TileSpawn] from an [IRandomSource] (GoF Strategy: concrete
/// strategy; FR-63, C-32, NFR-05).
///
/// Produces a `4` tile with `fourPerHundred` chances in 100 (otherwise `2`)
/// followed by a raw 32-bit slot draw for empty-cell selection.
class TileSpawnRecipe implements IPieceRecipe<TileSpawn> {
  /// Creates a recipe with [fourPerHundred] in `0 .. 100` (check
  /// `spawn-odds`).
  TileSpawnRecipe([int fourPerHundred = 10])
    : _fourPerHundred = fourPerHundred {
    if (fourPerHundred < 0 || fourPerHundred > _hundred) {
      throw InvalidValueError(
        'fourPerHundred $fourPerHundred is outside 0 .. $_hundred',
        'spawn-odds',
      );
    }
  }

  static const int _hundred = 100;

  final int _fourPerHundred;

  @override
  Draw<TileSpawn> draw(IRandomSource random) {
    final odds = random.nextBelow(_hundred);
    final slot = odds.next.next();
    final tile = NumberTile(odds.value < _fourPerHundred ? 4 : 2);
    return (value: TileSpawn(tile, slot.value), next: slot.next);
  }
}
