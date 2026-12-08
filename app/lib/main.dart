import 'package:flutter/widgets.dart';

import 'composition_root.dart';
import 'platform/database_opener.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();
  final audio = CompositionRoot.deviceAudio();
  AppLifecycleListener(onHide: audio.appHidden, onShow: audio.appShown);
  runApp(CompositionRoot(database: database, audio: audio).buildApp());
}
