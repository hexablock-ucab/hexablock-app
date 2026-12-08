import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the local database the way the running platform can (ADR-0007): the
/// SQLite file of the app-support folder on a phone, and SQLite compiled to
/// WebAssembly, kept in the browser's storage, in a browser. Either way the
/// progress and the saved games outlive the app. Nothing above this driver
/// knows which one runs.
///
/// `web/sqlite3.wasm` and `web/drift_worker.js` come from
/// `tool/fetch-web-sqlite.mjs`. A page served over plain HTTP on the local
/// network gets IndexedDB.
AppDatabase openAppDatabase() => AppDatabase(
  driftDatabase(
    name: 'hexablock',
    native: DriftNativeOptions(
      databasePath: () async =>
          '${(await getApplicationSupportDirectory()).path}/hexablock.sqlite',
    ),
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
      onResult: (opened) {
        if (opened.missingFeatures.isNotEmpty) {
          debugPrint(
            'database: using ${opened.chosenImplementation.name}, the browser '
            'lacks ${opened.missingFeatures.map((f) => f.name).join(', ')}',
          );
        }
      },
    ),
  ),
);
