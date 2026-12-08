import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:path_provider/path_provider.dart';

import 'composition_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final folder = await getApplicationSupportDirectory();
  final database = AppDatabase.file('${folder.path}/hexablock.sqlite');
  final audio = CompositionRoot.deviceAudio();
  AppLifecycleListener(onHide: audio.appHidden, onShow: audio.appShown);
  runApp(await CompositionRoot(database: database, audio: audio).buildApp());
}
