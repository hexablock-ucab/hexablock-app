import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_icons.dart';
import 'design_tokens.g.dart';
import 'onix_page_transitions.dart';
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

  /// The status bar over a screen of [brightness]: icons that are read on it
  /// (Android takes theirs, iOS the one of what is under them).
  static SystemUiOverlayStyle statusBar(Brightness brightness) =>
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: brightness,
        statusBarIconBrightness: brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      );

  static ThemeData _build(String name, Brightness brightness) {
    final tokens = DesignColors(name);
    final textColor = tokens.color('text');
    // The white veil of the dark theme (spec §2.4), black in the light one.
    final veil = brightness == Brightness.dark ? Colors.white : Colors.black;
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
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const OnixPageTransitions(),
        },
      ),
      // The chevron of the interface in place of the platform's arrow.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => const StrokeIcon(OnixIcons.back),
      ),
      appBarTheme: AppBarTheme(
        // Transparent over the Ónix background (spec §6.1), with the bar
        // title of the HUD and icons in `primary-deep` (§2.4).
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        // Flutter reads a transparent bar as a dark one.
        systemOverlayStyle: statusBar(brightness),
        foregroundColor: textColor,
        iconTheme: IconThemeData(color: tokens.color('primary-deep'), size: 22),
        actionsIconTheme: IconThemeData(
          color: tokens.color('primary-deep'),
          size: 22,
        ),
        titleTextStyle: textTheme.titleMedium?.copyWith(color: textColor),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // The app plays its own sound (spec §10.3), not the phone's.
          enableFeedback: false,
          backgroundColor: tokens.color('primary'),
          foregroundColor: tokens.color('text-on-accent'),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: _shape(14),
          textStyle: OnixType.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          enableFeedback: false,
          backgroundColor: veil.withValues(alpha: .06),
          foregroundColor: textColor,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          side: BorderSide(color: tokens.color('line')),
          shape: _shape(14),
          textStyle: OnixType.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          enableFeedback: false,
          foregroundColor: tokens.color('primary-text'),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: _shape(14),
          textStyle: OnixType.smallButton,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          enableFeedback: false,
          foregroundColor: tokens.color('primary-deep'),
          minimumSize: const Size(48, 48),
          iconSize: 22,
          shape: _shape(14),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          enableFeedback: false,
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          shape: WidgetStatePropertyAll(_shape(14)),
          side: WidgetStatePropertyAll(BorderSide(color: tokens.color('line'))),
          textStyle: const WidgetStatePropertyAll(OnixType.smallButton),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? veil.withValues(alpha: .08)
                : veil.withValues(alpha: .03),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? tokens.color('primary-text')
                : mutedColor,
          ),
          iconColor: WidgetStatePropertyAll(tokens.color('primary-text')),
        ),
      ),
      switchTheme: SwitchThemeData(
        // 46 × 28 with a 22 thumb: off, a veil of 14 % with a `primary-deep`
        // thumb; on, gold with a dark thumb (spec §2.4).
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.color('star')
              : veil.withValues(alpha: .14),
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.color('text-on-accent')
              : tokens.color('primary-deep'),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: const WidgetStatePropertyAll(null),
      ),
      chipTheme: ChipThemeData(
        // Pills of spec §2.4 with a `line` edge; the chosen one turns gold
        // on a slightly brighter veil, like the chosen segment.
        backgroundColor: veil.withValues(alpha: .03),
        selectedColor: veil.withValues(alpha: .08),
        side: BorderSide(color: tokens.color('line')),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: OnixType.smallButton.copyWith(color: mutedColor),
        secondaryLabelStyle: OnixType.smallButton.copyWith(
          color: tokens.color('primary-text'),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
      cardTheme: CardThemeData(
        color: tokens.color('plate'),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: _shape(18, tokens.color('line')),
      ),
      listTileTheme: ListTileThemeData(
        enableFeedback: false,
        iconColor: tokens.color('primary-deep'),
        minTileHeight: 48,
        titleTextStyle: OnixType.body.copyWith(fontSize: 15, color: textColor),
        subtitleTextStyle: OnixType.label.copyWith(color: mutedColor),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.color('line'),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.color('surface-2'),
        surfaceTintColor: Colors.transparent,
        shape: _shape(28, tokens.color('line-strong')),
        titleTextStyle: textTheme.headlineLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.color('surface-2'),
        surfaceTintColor: Colors.transparent,
        shape: _shape(28, tokens.color('line-strong')),
      ),
      snackBarTheme: SnackBarThemeData(
        // The toast of spec §2.4: radius 16, text 15, a gold edge.
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.color('surface'),
        contentTextStyle: OnixType.body.copyWith(
          fontSize: 15,
          color: textColor,
        ),
        shape: _shape(16, tokens.color('chip-border')),
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: veil.withValues(alpha: .06),
        labelStyle: OnixType.body.copyWith(color: mutedColor),
        floatingLabelStyle: OnixType.label.copyWith(
          color: tokens.color('primary-text'),
        ),
        border: _field(tokens.color('line')),
        enabledBorder: _field(tokens.color('line')),
        focusedBorder: _field(tokens.color('primary-text')),
        errorBorder: _field(tokens.color('danger')),
        focusedErrorBorder: _field(tokens.color('danger')),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.color('primary-text'),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [tokens],
    );
  }
}

RoundedRectangleBorder _shape(double radius, [Color? border]) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: border == null ? BorderSide.none : BorderSide(color: border),
    );

OutlineInputBorder _field(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(14),
  borderSide: BorderSide(color: color),
);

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
