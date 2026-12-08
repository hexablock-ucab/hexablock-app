import 'package:material_ui/material_ui.dart';

import '../theme/hexablock_theme.dart';
import 'hex_board_renderer.dart';

/// The palette keys of the board views, mapped to the colors of the theme:
/// the six tile colors by name, `piece-<id>` cycling through them, the
/// empty cell, the outline and the ink.
abstract final class BoardPalette {
  static const List<String> _tiles = [
    'red',
    'orange',
    'yellow',
    'green',
    'cyan',
    'violet',
  ];

  static const List<int> _mergeValues = [
    2,
    4,
    8,
    16,
    32,
    64,
    128,
    256,
    512,
    1024,
    2048,
  ];

  /// The palette of the theme of [context], for boards of up to
  /// [pieces] Hexa Fit pieces.
  static Map<String, Color> of(BuildContext context, {int pieces = 12}) {
    final colors = DesignColors.of(context);
    return {
      for (final name in _tiles) name: colors.color('tile-$name'),
      for (var id = 0; id < pieces; id++)
        'piece-$id': colors.color('tile-${_tiles[(id + 4) % _tiles.length]}'),
      for (final value in _mergeValues)
        'merge-$value': colors.color('merge-$value'),
      'merge-4096': colors.color('merge-2048'),
      'merge-8192': colors.color('merge-2048'),
      HexBoardRenderer.emptyKey: colors.color('cell-empty'),
      HexBoardRenderer.lineKey: colors.color('line-strong'),
      HexBoardRenderer.inkKey: colors.color('ink-on-tile'),
      HexBoardRenderer.dropValidKey: colors.color('drop-valid'),
      HexBoardRenderer.dropValidFillKey: colors.color('drop-valid-fill'),
      HexBoardRenderer.dropInvalidKey: colors.color('drop-invalid'),
      HexBoardRenderer.dropInvalidFillKey: colors.color('drop-invalid-fill'),
    };
  }
}
