/// Opens the local database the way the running platform can (ADR-0007): a
/// SQLite file on phones and desktops, SQLite compiled to WebAssembly in a
/// browser. The conditional export keeps `dart:io` and `dart:ffi` out of the
/// web build, and nothing above this driver knows which one runs.
library;

export 'database_opener_native.dart'
    if (dart.library.js_interop) 'database_opener_web.dart';
