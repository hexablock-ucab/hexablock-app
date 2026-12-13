import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How strong a touch the player feels is.
enum TouchStrength { selection, light, medium, heavy }

/// What makes the phone shake, so `PhoneVibration` does not depend on how
/// each system does it.
abstract interface class IHapticDevice {
  /// One touch of [strength].
  void touch(TouchStrength strength);
}

/// The haptics of the system, felt on an iPhone.
class SystemHaptics implements IHapticDevice {
  /// The haptics of the system.
  const SystemHaptics();

  @override
  void touch(TouchStrength strength) => switch (strength) {
    TouchStrength.selection => HapticFeedback.selectionClick(),
    TouchStrength.light => HapticFeedback.lightImpact(),
    TouchStrength.medium => HapticFeedback.mediumImpact(),
    TouchStrength.heavy => HapticFeedback.heavyImpact(),
  }.ignore();
}

/// The vibrator of an Android phone (`MainActivity`). The system haptics are
/// those of touching a key: they stay silent while the phone has touch
/// vibration off, and many phones do not make them felt. The app has its own
/// switch.
class AndroidVibrator implements IHapticDevice {
  /// The vibrator of the phone.
  const AndroidVibrator();

  static const MethodChannel _channel = MethodChannel('hexablock/vibrator');

  @override
  void touch(TouchStrength strength) => _channel
      .invokeMethod<void>('vibrate', strength.name)
      .catchError((Object error) => debugPrint('vibrator: $error'))
      .ignore();
}
