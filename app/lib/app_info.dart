import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The version the player sees in the credits (S20). It is the `version`
/// of `app/pubspec.yaml` without the build number; a test keeps them equal.
const String appVersion = '0.1.0';

/// The packages whose license the app registers itself, with the name of the
/// license; the licenses screen lists them apart from Flutter's.
const Map<String, String> appLicensedPackages = {
  'Geist': 'SIL Open Font License 1.1',
};

bool _licensesRegistered = false;

/// Registers the bundled third-party asset licenses (Geist, SIL OFL 1.1) in
/// Flutter's [LicenseRegistry] so `showLicensePage` displays them (spec §6.7).
void registerAppLicenses() {
  if (_licensesRegistered) {
    return;
  }
  _licensesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/OFL-Geist.txt');
    yield LicenseEntryWithLineBreaks(const ['Geist'], ofl);
  });
}
