import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/app_info.dart';
import 'package:hexablock_app/theme/hexablock_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_test_api.dart';

void main() {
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
