import 'package:material_ui/material_ui.dart';

import 'design_tokens.g.dart';

/// The dark and light themes of the mockups (FR-18), built from the design
/// tokens of `docs/ui/tokens.json`.
abstract final class HexaBlockTheme {
  /// The dark theme, the default one.
  static ThemeData dark() => _build('dark', Brightness.dark);

  /// The light theme.
  static ThemeData light() => _build('light', Brightness.light);

  static ThemeData _build(String name, Brightness brightness) {
    final tokens = DesignColors(name);
    final scheme = ColorScheme(
      brightness: brightness,
      primary: tokens.color('primary'),
      onPrimary: tokens.color('text-on-accent'),
      primaryContainer: tokens.color('surface-2'),
      onPrimaryContainer: tokens.color('text'),
      secondary: tokens.color('secondary'),
      onSecondary: tokens.color('bg'),
      error: tokens.color('danger'),
      onError: tokens.color('bg'),
      errorContainer: tokens.color('surface-2'),
      onErrorContainer: tokens.color('danger'),
      surface: tokens.color('surface'),
      surfaceContainerHigh: tokens.color('surface-2'),
      surfaceContainerHighest: tokens.color('surface-2'),
      onSurface: tokens.color('text'),
      onSurfaceVariant: tokens.color('text-muted'),
      outline: tokens.color('line'),
      outlineVariant: tokens.color('line-strong'),
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.color('bg'),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.color('bg'),
        foregroundColor: tokens.color('text'),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [tokens],
    );
  }
}

/// The colors of one theme by token name, for what Material has no slot for
/// (the color of each game, the tiles).
class DesignColors extends ThemeExtension<DesignColors> {
  /// The colors of the theme [name] (`dark` or `light`).
  DesignColors(this.name) : _colors = designColorsByTheme[name] ?? const {};

  /// The theme.
  final String name;

  final Map<String, int> _colors;

  /// The color of [token]; transparent when the theme has no such token.
  Color color(String token) => Color(_colors[token] ?? 0x00000000);

  /// The color of the game [gameId]: token `variant-<name>` for `hexa-<name>`.
  Color gameColor(String gameId) =>
      color('variant-${gameId.replaceFirst('hexa-', '')}');

  /// The colors of the theme of [context].
  static DesignColors of(BuildContext context) =>
      Theme.of(context).extension<DesignColors>() ?? DesignColors('dark');

  @override
  DesignColors copyWith() => this;

  @override
  DesignColors lerp(DesignColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}
