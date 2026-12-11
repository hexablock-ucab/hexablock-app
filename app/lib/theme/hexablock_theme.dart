import 'package:material_ui/material_ui.dart';

import 'design_tokens.g.dart';
import 'onix_type.dart';

/// The dark and light themes of the Ónix direction (FR-18), built from the
/// design tokens of `docs/ui/tokens.json` with the Geist typeface (spec §2.3).
abstract final class HexaBlockTheme {
  /// The bundled UI typeface family declared in `pubspec.yaml` (spec §2.3).
  static const String fontFamily = OnixType.family;

  /// Tabular numerals applied to scores, moves, timers and tile values (§2.3).
  static const List<FontFeature> tabularFigures = OnixType.tabular;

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
    // Each Material role takes its named Ónix style (spec §2.3).
    TextStyle? take(TextStyle? base, TextStyle onix, [Color? color]) =>
        base?.merge(onix).copyWith(color: color ?? textColor);
    final textTheme = baseText.copyWith(
      displaySmall: take(baseText.displaySmall, OnixType.resultPoints),
      headlineLarge: take(baseText.headlineLarge, OnixType.sheetTitle),
      headlineMedium: take(baseText.headlineMedium, OnixType.brand),
      headlineSmall: take(baseText.headlineSmall, OnixType.hudFigure),
      titleLarge: take(baseText.titleLarge, OnixType.cardTitle),
      titleMedium: take(baseText.titleMedium, OnixType.barTitle),
      bodyLarge: take(baseText.bodyLarge, OnixType.body),
      bodyMedium: take(baseText.bodyMedium, OnixType.body),
      bodySmall: take(baseText.bodySmall, OnixType.subtitle, mutedColor),
      labelLarge: take(baseText.labelLarge, OnixType.button),
      labelMedium: take(baseText.labelMedium, OnixType.label, mutedColor),
      labelSmall: take(baseText.labelSmall, OnixType.label, mutedColor),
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
