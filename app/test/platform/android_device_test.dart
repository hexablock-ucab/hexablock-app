import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/haptic_device.dart';
import 'package:hexablock_app/platform/launch_appearance.dart';
import 'package:hexablock_application/hexablock_application.dart';

void main() {
  testWidgets('should_run_the_vibrator_when_android_gives_a_touch', (
    tester,
  ) async {
    final calls = _listen(tester, 'hexablock/vibrator');

    const AndroidVibrator().touch(TouchStrength.medium);

    expect(calls, ['vibrate medium']);
  });

  testWidgets('should_tell_android_the_theme_when_it_changes', (tester) async {
    final calls = _listen(tester, 'hexablock/appearance');

    AndroidLaunchAppearance()
      ..follow(ThemeChoice.dark)
      ..follow(ThemeChoice.dark)
      ..follow(ThemeChoice.system);

    expect(calls, ['follow dark', 'follow system']);
  });

  test('should_ask_for_the_permission_to_vibrate_when_installed', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android.permission.VIBRATE'));
  });
}

/// The calls sent through [channel], as "method argument".
List<String> _listen(WidgetTester tester, String channel) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    MethodChannel(channel),
    (call) async {
      calls.add('${call.method} ${call.arguments}');
      return null;
    },
  );
  return calls;
}
