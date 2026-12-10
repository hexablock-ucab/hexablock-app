import 'package:material_ui/material_ui.dart';

import 'design_tokens.g.dart';

/// The dark and light themes of the Ónix direction (FR-18), built from the
/// design tokens of `docs/ui/tokens.json` with the Geist typeface (spec §2.3).
abstract final class HexaBlockTheme {
  /// The bundled UI typeface family declared in `pubspec.yaml` (spec §2.3).
  static const String fontFamily = 'Geist';

  /// Tabular numerals applied to scores, moves, timers and tile values (§2.3).
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// The dark theme, the default one.
  static ThemeData dark() => _build('dark', Brightness.dark);

  /// The light theme.
  static ThemeData light() => _build('light', Brightness.light);

  static ThemeData _build(String name, Brightness brightness) {
    final tokens = DesignColors(name);
    final textColor = tokens.color('text');
    final mutedColor = tokens.color('text-muted');
    final scheme = ColorScheme(
      brightness: brightness,
      primary: tokens.color('primary'),
      onPrimary: tokens.color('text-on-accent'),
      primaryContainer: tokens.color('surface-2'),
      onPrimaryContainer: textColor,
      secondary: tokens.color('secondary'),
      onSecondary: tokens.color('bg'),
      error: tokens.color('danger'),
      onError: tokens.color('bg'),
      errorContainer: tokens.color('surface-2'),
      onErrorContainer: tokens.color('danger'),
      surface: tokens.color('surface'),
      surfaceContainerHigh: tokens.color('surface-2'),
      surfaceContainerHighest: tokens.color('surface-2'),
      onSurface: textColor,
      onSurfaceVariant: mutedColor,
      outline: tokens.color('line'),
      outlineVariant: tokens.color('line-strong'),
    );
    final baseText =
        (brightness == Brightness.dark
                ? Typography.material2021().white
                : Typography.material2021().black)
            .apply(
              fontFamily: fontFamily,
              bodyColor: textColor,
              displayColor: textColor,
            );
    final textTheme = baseText.copyWith(
      displaySmall: baseText.displaySmall?.copyWith(
        fontSize: 40,
        fontWeight: FontWeight.w600,
        height: 1.1,
        fontFeatures: tabularFigures,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 27,
        fontWeight: FontWeight.w600,
        height: 1.1,
        letterSpacing: -0.675,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.15,
        letterSpacing: -0.22,
        fontFeatures: tabularFigures,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 25,
        fontWeight: FontWeight.w600,
        height: 1.1,
        letterSpacing: -0.5,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.17,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: mutedColor,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.3,
        color: mutedColor,
      ),
    );
    return ThemeData(
      fontFamily: fontFamily,
      textTheme: textTheme,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.color('bg'),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.color('bg'),
        foregroundColor: textColor,
        titleTextStyle: textTheme.titleMedium?.copyWith(color: textColor),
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
