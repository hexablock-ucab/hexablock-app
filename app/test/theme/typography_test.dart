import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/app_info.dart';
import 'package:hexablock_app/theme/hexablock_theme.dart';
import 'package:hexablock_app/theme/onix_type.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_test_api.dart';

void main() {
  onixTypeScale();

  test('should_use_geist_font_family_when_building_dark_and_light_themes', () {
    final themes = [HexaBlockTheme.dark(), HexaBlockTheme.light()];

    for (final theme in themes) {
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Geist');
      expect(theme.textTheme.headlineMedium?.fontFamily, 'Geist');
      expect(theme.textTheme.headlineSmall?.fontFamily, 'Geist');
      expect(theme.textTheme.titleLarge?.fontFamily, 'Geist');
      expect(theme.textTheme.labelMedium?.fontFamily, 'Geist');
      expect(
        theme.textTheme.headlineSmall?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    }
  });

  testWidgets(
    'should_render_hud_figures_with_geist_and_tabular_figures_when_playing',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheGame('hexa-lines');

      final scoreText = tester.widget<Text>(find.text('0').first);
      final style = scoreText.style;

      expect(style?.fontFamily, 'Geist');
      expect(style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    },
  );

  testWidgets(
    'should_credit_geist_font_and_register_its_license_when_credits_open',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();

      await app.whenThePlayerOpensTheCredits();

      expect(find.text('Geist'), findsOneWidget);
      expect(find.text('OFL 1.1'), findsOneWidget);

      registerAppLicenses();
      final entries = await LicenseRegistry.licenses.toList();
      final geistEntries = entries.where((e) => e.packages.contains('Geist'));
      expect(geistEntries, isNotEmpty);
      expect(
        geistEntries.first.paragraphs.map((p) => p.text).join('\n'),
        contains('SIL OPEN FONT LICENSE Version 1.1'),
      );
    },
  );
}

void onixTypeScale() {
  test(
    'should_follow_the_onix_type_scale_when_a_widget_takes_a_named_style',
    () {
      // Size, weight, line height and tracking in em of spec §2.3.
      final expected =
          <String, (TextStyle, double, FontWeight, double?, double)>{
            'brand': (OnixType.brand, 27, FontWeight.w600, 1.1, -0.025),
            'cardTitle': (OnixType.cardTitle, 25, FontWeight.w600, 1.1, -0.02),
            'sheetTitle': (
              OnixType.sheetTitle,
              26,
              FontWeight.w600,
              1.15,
              -0.02,
            ),
            'resultPoints': (
              OnixType.resultPoints,
              40,
              FontWeight.w600,
              1.1,
              0,
            ),
            'comboLabel': (OnixType.comboLabel, 34, FontWeight.w600, null, 0),
            'hudFigure': (OnixType.hudFigure, 22, FontWeight.w600, 1.15, -0.01),
            'barTitle': (OnixType.barTitle, 17, FontWeight.w600, null, -0.01),
            'button': (OnixType.button, 16, FontWeight.w600, null, 0),
            'smallButton': (OnixType.smallButton, 14, FontWeight.w600, null, 0),
            'body': (OnixType.body, 15, FontWeight.w400, 1.45, 0),
            'subtitle': (OnixType.subtitle, 14, FontWeight.w400, null, 0),
            'label': (OnixType.label, 12, FontWeight.w400, 1.3, 0),
            'plus': (OnixType.plus, 17, FontWeight.w600, null, 0),
          };

      final wrong = [
        for (final MapEntry(key: name, value: (style, size, weight, height, em))
            in expected.entries)
          if (style.fontFamily != 'Geist' ||
              style.fontSize != size ||
              style.fontWeight != weight ||
              style.height != height ||
              (style.letterSpacing ?? 0) != size * em)
            name,
      ];

      expect(wrong, isEmpty);
    },
  );

  test('should_use_tabular_figures_when_a_style_shows_numbers', () {
    final numeric = [
      OnixType.resultPoints,
      OnixType.hudFigure,
      OnixType.plus,
      OnixType.comboLabel,
    ];

    final missing = numeric.where(
      (s) =>
          !(s.fontFeatures ?? []).contains(const FontFeature.tabularFigures()),
    );

    expect(missing, isEmpty);
  });

  testWidgets('should_write_hud_labels_without_capitals_when_playing', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();

    await app.whenThePlayerOpensTheGame('hexa-lines');

    app.thenTheStatLabelReads('statScore');
  });
}
