import 'package:flutter/foundation.dart';

/// A package and the license entries it appears in.
typedef LicensedPackage = ({String name, List<LicenseEntry> entries});

/// Every package of the license registry, those of the game apart from those
/// of Flutter and its packages, each group in alphabetical order (spec §6.7).
class LicenseGroups {
  /// Groups [entries]; [ownPackages] are the ones the game registers.
  LicenseGroups(
    Iterable<LicenseEntry> entries, {
    required Set<String> ownPackages,
  }) {
    final byPackage = <String, List<LicenseEntry>>{};
    for (final entry in entries) {
      for (final package in entry.packages) {
        (byPackage[package] ??= []).add(entry);
      }
    }
    final names = byPackage.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    List<LicensedPackage> pick({required bool own}) => [
      for (final name in names)
        if (ownPackages.contains(name) == own)
          (name: name, entries: byPackage[name]!),
    ];
    game = pick(own: true);
    packages = pick(own: false);
  }

  /// The packages of the game.
  late final List<LicensedPackage> game;

  /// Flutter and its packages.
  late final List<LicensedPackage> packages;
}
