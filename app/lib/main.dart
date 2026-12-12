import 'package:flutter/widgets.dart';

import 'app_info.dart';
import 'composition_root.dart';
import 'platform/database_opener.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppLicenses();
  final audio = CompositionRoot.deviceAudio();
  AppLifecycleListener(onHide: audio.appHidden, onShow: audio.appShown);
  runApp(
    await CompositionRoot(database: openAppDatabase(), audio: audio).buildApp(),
  );
}
