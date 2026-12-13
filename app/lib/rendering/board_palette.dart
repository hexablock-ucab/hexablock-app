import 'package:material_ui/material_ui.dart';

import '../theme/hexablock_theme.dart';
import 'hex_board_renderer.dart';
import 'onix/tray_painter.dart';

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
    4096,
    8192,
    16384,
  ];

  /// The tile color name (`red` … `violet`) a palette key shows: Hexa Fit
  /// pieces `piece-<id>` cycle through the six colors.
  static String tileKeyOf(String key) {
    if (!key.startsWith('piece-')) {
      return key;
    }
    final id = int.tryParse(key.substring('piece-'.length)) ?? 0;
    return _tiles[(id + 4) % _tiles.length];
  }

  /// The Ónix tray painter in the well colors of [palette], so a screen
  /// draws the tray box without knowing the board's palette keys.
  static TrayPainter trayOf(Map<String, Color> palette) => TrayPainter(
    well: palette[HexBoardRenderer.wellKey] ?? const Color(0xFF0E0F11),
    wellStrong:
        palette[HexBoardRenderer.wellStrongKey] ?? const Color(0xFF0A0B0C),
  );

  /// The palette of the theme of [context], for boards of up to
  /// [pieces] Hexa Fit pieces.
  static Map<String, Color> of(BuildContext context, {int pieces = 12}) {
    final colors = DesignColors.of(context);
    return {
      for (final name in _tiles) name: colors.color('tile-$name'),
      for (var id = 0; id < pieces; id++)
        'piece-$id': colors.color('tile-${tileKeyOf('piece-$id')}'),
      for (final value in _mergeValues)
        'merge-$value': colors.color('merge-$value'),
      HexBoardRenderer.emptyKey: colors.color('cell-empty'),
      HexBoardRenderer.plateKey: colors.color('plate'),
      HexBoardRenderer.plateSideLeftKey: colors.color('plate-side-left'),
      HexBoardRenderer.plateSideRightKey: colors.color('plate-side-right'),
      HexBoardRenderer.wellKey: colors.color('well'),
      HexBoardRenderer.wellStrongKey: colors.color('well-strong'),
      HexBoardRenderer.lineKey: colors.color('line-strong'),
      HexBoardRenderer.inkKey: colors.color('ink-on-tile'),
      HexBoardRenderer.dropValidKey: colors.color('drop-valid'),
      HexBoardRenderer.dropValidFillKey: colors.color('drop-valid-fill'),
      HexBoardRenderer.dropInvalidKey: colors.color('drop-invalid'),
      HexBoardRenderer.dropInvalidFillKey: colors.color('drop-invalid-fill'),
    };
  }
}
