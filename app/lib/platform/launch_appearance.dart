import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hexablock_application/hexablock_application.dart';

/// The screen the system shows before the app draws its first frame.
abstract interface class ILaunchAppearance {
  /// Shows it, from the next start on, with the theme of [choice].
  void follow(ThemeChoice choice);
}

/// A system whose launch screen only follows the phone: an iPhone.
class PhoneLaunchAppearance implements ILaunchAppearance {
  /// Changes nothing.
  const PhoneLaunchAppearance();

  @override
  void follow(ThemeChoice choice) {}
}

/// The launch screen of Android 12 or later, which takes the theme the app
/// tells the system (`MainActivity`). Earlier versions follow the phone.
class AndroidLaunchAppearance implements ILaunchAppearance {
  static const MethodChannel _channel = MethodChannel('hexablock/appearance');

  ThemeChoice? _told;

  @override
  void follow(ThemeChoice choice) {
    if (choice == _told) {
      return;
    }
    _told = choice;
    _channel
        .invokeMethod<void>('follow', choice.name)
        .catchError((Object error) => debugPrint('appearance: $error'))
        .ignore();
  }
}
