import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import 'number_tile.dart';

/// One spawned tile and the raw draw used to pick its empty cell (FR-63, C-32,
/// NFR-05).
///
/// Holds a tile of value 2 or 4 and a 32-bit unsigned [slotDraw] so selecting
/// the empty cell is deterministic and independent of board size.
class TileSpawn {
  /// Creates a spawn of [tile] (value 2 or 4, check `spawn-tile`) with
  /// [slotDraw] in `0 .. 2^32 - 1` (check `spawn-slot-draw`).
  TileSpawn(NumberTile tile, int slotDraw)
    : _tile = tile,
      _slotDraw = slotDraw {
    if (tile.value != 2 && tile.value != 4) {
      throw InvalidValueError(
        'spawn tile value ${tile.value} must be 2 or 4',
        'spawn-tile',
      );
    }
    if (slotDraw < 0 || slotDraw > _maxSlotDraw) {
      throw InvalidValueError(
        'slot draw $slotDraw is outside 0 .. $_maxSlotDraw',
        'spawn-slot-draw',
      );
    }
  }

  static const int _maxSlotDraw = 0xFFFFFFFF;

  final NumberTile _tile;
  final int _slotDraw;

  /// The spawned tile (value 2 or 4).
  NumberTile get tile => _tile;

  /// Selects the empty coordinate `empty[slotDraw % empty.length]`.
  Coordinate selectCell(List<Coordinate> empty) {
    if (empty.isEmpty) {
      throw StateError('cannot select a spawn cell on a full board');
    }
    return empty[_slotDraw % empty.length];
  }
}
