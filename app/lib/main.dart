import 'package:flutter/widgets.dart';

import 'composition_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await CompositionRoot().buildApp());
}
