import 'dart:io';

import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the SQLite file of the app-support folder, creating it on first use,
/// so the progress and the saved games outlive the app (ADR-0007).
Future<AppDatabase> openAppDatabase() async {
  final folder = await getApplicationSupportDirectory();
  return AppDatabase(
    NativeDatabase.createInBackground(File('${folder.path}/hexablock.sqlite')),
  );
}
