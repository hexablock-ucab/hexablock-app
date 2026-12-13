import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The app's own screen of open-source licenses (spec 6.7).
void main() {
  testWidgets(
    'should_show_every_entry_of_the_registry_when_the_licenses_are_opened',
    (tester) async {
      // Only these entries: the real registry holds hundreds.
      LicenseRegistry.reset();
      LicenseRegistry.addLicense(
        () => Stream.fromIterable([
          const LicenseEntryWithLineBreaks(['first_package'], 'First text.'),
          const LicenseEntryWithLineBreaks(['other_package'], 'Other text.'),
        ]),
      );
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheCredits();

      await app.whenThePlayerOpensTheLicenses();

      // The two added here and Geist, which the app registers.
      await app.thenThePackagesAreListed([
        'Geist',
        'first_package',
        'other_package',
      ]);
    },
  );

  testWidgets('should_show_the_full_text_when_the_player_taps_a_package', (
    tester,
  ) async {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['text_package'], 'The whole text.'),
      ),
    );
    final app = AppTestApi(tester).givenAFreshInstallation();
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheCredits();
    await app.whenThePlayerOpensTheLicenses();

    await app.whenThePlayerOpensTheLicenseOf('text_package');

    app.thenTheTextIsShown('The whole text.');
  });
}
