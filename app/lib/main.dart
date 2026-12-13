import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'app_info.dart';
import 'composition_root.dart';
import 'platform/database_opener.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A build for frame-by-frame comparisons with the prototype slows every
  // animation (`--dart-define=HB_SLOW_MOTION=8`); a normal build keeps 1.
  const slowMotion = int.fromEnvironment('HB_SLOW_MOTION', defaultValue: 1);
  timeDilation = slowMotion.toDouble();
  registerAppLicenses();
  final audio = CompositionRoot.deviceAudio();
  AppLifecycleListener(onHide: audio.appHidden, onShow: audio.appShown);
  runApp(
    await CompositionRoot(
      database: openAppDatabase(),
      audio: audio,
      haptics: CompositionRoot.deviceHaptics(defaultTargetPlatform),
      launchAppearance: CompositionRoot.deviceLaunchAppearance(
        defaultTargetPlatform,
      ),
      showsSplash: true,
    ).buildApp(),
  );
}
