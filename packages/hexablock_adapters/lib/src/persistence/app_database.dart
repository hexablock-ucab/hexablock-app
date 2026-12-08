import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Local SQLite database for progress, pending sync marks, saved games,
/// last-played state, downloaded levels and the level sync cursor
/// (ADR-0007, ADR-0009, ADR-0012).
///
/// Plain Dart: accepts any [QueryExecutor] so integration tests pass
/// `NativeDatabase.memory()` (C-24a) and the app passes the platform executor.
class AppDatabase extends GeneratedDatabase {
  /// Opens the database over [executor].
  AppDatabase(super.executor);

  /// Opens an in-memory SQLite database (for tests and local composition).
  factory AppDatabase.inMemory() => AppDatabase(NativeDatabase.memory());

  /// Opens the SQLite file at [path], creating it on first use, so the
  /// progress and the saved games outlive the app (ADR-0007).
  factory AppDatabase.file(String path) =>
      AppDatabase(NativeDatabase.createInBackground(File(path)));

  @override
  int get schemaVersion => 2;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await customStatement('''
        CREATE TABLE IF NOT EXISTS progress (
          owner_id TEXT NOT NULL,
          game_id TEXT NOT NULL,
          level_id TEXT NOT NULL,
          stats TEXT NOT NULL,
          achieved_at TEXT NOT NULL,
          PRIMARY KEY (owner_id, game_id, level_id)
        )
      ''');
      await customStatement('''
        CREATE TABLE IF NOT EXISTS pending_sync (
          owner_id TEXT NOT NULL,
          game_id TEXT NOT NULL,
          PRIMARY KEY (owner_id, game_id)
        )
      ''');
      await customStatement('''
        CREATE TABLE IF NOT EXISTS saved_games (
          game_id TEXT NOT NULL PRIMARY KEY,
          level_id TEXT NOT NULL DEFAULT '',
          payload TEXT NOT NULL
        )
      ''');
      await customStatement('''
        CREATE TABLE IF NOT EXISTS last_played (
          slot INTEGER NOT NULL PRIMARY KEY CHECK (slot = 1),
          game_id TEXT NOT NULL,
          level_id TEXT NOT NULL
        )
      ''');
      await customStatement('''
        CREATE TABLE IF NOT EXISTS downloaded_levels (
          level_id TEXT NOT NULL,
          game_id TEXT NOT NULL,
          number INTEGER NOT NULL,
          version INTEGER NOT NULL,
          difficulty INTEGER NOT NULL,
          document TEXT NOT NULL,
          PRIMARY KEY (level_id, version)
        )
      ''');
      await customStatement('''
        CREATE TABLE IF NOT EXISTS sync_state (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await customStatement(
          "ALTER TABLE saved_games ADD COLUMN level_id TEXT NOT NULL DEFAULT ''",
        );
      }
    },
  );
}
