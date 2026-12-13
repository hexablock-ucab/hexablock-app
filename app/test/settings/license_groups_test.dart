import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/settings/license_groups.dart';

// The licenses of the game apart from those of Flutter (spec 6.7).
void main() {
  LicenseEntry entry(List<String> packages) =>
      LicenseEntryWithLineBreaks(packages, 'text');

  test(
    'should_put_the_licenses_of_the_game_apart_when_the_registry_is_grouped',
    () {
      final entries = [
        entry(['args']),
        entry(['Geist']),
      ];

      final groups = LicenseGroups(entries, ownPackages: {'Geist'});

      expect(groups.game.map((p) => p.name), ['Geist']);
      expect(groups.packages.map((p) => p.name), ['args']);
    },
  );

  test(
    'should_sort_every_package_and_count_its_licenses_when_entries_repeat',
    () {
      final entries = [
        entry(['zlib', 'OpenSSL']),
        entry(['args']),
        entry(['zlib']),
      ];

      final groups = LicenseGroups(entries, ownPackages: {});

      expect(groups.packages.map((p) => p.name), ['args', 'OpenSSL', 'zlib']);
      expect(groups.packages.map((p) => p.entries.length), [1, 1, 2]);
    },
  );
}
