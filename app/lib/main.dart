import 'package:flutter/widgets.dart';

import 'composition_root.dart';
import 'platform/database_opener.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final audio = CompositionRoot.deviceAudio();
  AppLifecycleListener(onHide: audio.appHidden, onShow: audio.appShown);
  runApp(CompositionRoot(database: openAppDatabase(), audio: audio).buildApp());
}
