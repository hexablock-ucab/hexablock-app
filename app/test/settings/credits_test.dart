import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/app_info.dart';
import 'package:hexablock_application/hexablock_application.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_show_the_team_and_the_version_when_the_player_opens_the_credits',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();

      await app.whenThePlayerOpensTheCredits();

      await app.thenTheCreditsShowTheTeamAndTheVersion(Language.es);
    },
  );

  testWidgets(
    'should_open_the_open_source_licenses_when_the_player_taps_their_row',
    (tester) async {
      final app = AppTestApi(tester).givenAFreshInstallation();
      await app.whenThePlayerStartsTheApp();
      await app.whenThePlayerOpensTheCredits();

      await app.whenThePlayerOpensTheLicenses();

      app.thenTheLicensesAreShown();
    },
  );

  test('should_match_the_pubspec_version_when_the_credits_show_it', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();

    final version = pubspec
        .firstWhere((line) => line.startsWith('version:'))
        .split(':')
        .last
        .trim()
        .split('+')
        .first;

    expect(appVersion, version);
  });
}
