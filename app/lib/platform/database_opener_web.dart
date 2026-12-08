import 'package:drift/wasm.dart';
import 'package:flutter/foundation.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';

/// Opens SQLite compiled to WebAssembly, kept in the browser's storage, so the
/// progress and the saved games outlive a reload (ADR-0007).
///
/// `web/sqlite3.wasm` and `web/drift_worker.js` come from
/// `tool/fetch-web-sqlite.mjs`. Drift picks the best storage the browser
/// offers; a page served over plain HTTP on the local network gets IndexedDB.
// Adapted from: Drift, Web support, https://drift.simonbinder.eu/platforms/web/
Future<AppDatabase> openAppDatabase() async {
  final opened = await WasmDatabase.open(
    databaseName: 'hexablock',
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
  );
  if (opened.chosenImplementation == WasmStorageImplementation.inMemory) {
    debugPrint(
      'database: this browser keeps nothing after a reload '
      '(missing ${opened.missingFeatures})',
    );
  }
  return AppDatabase(opened.resolvedExecutor);
}
