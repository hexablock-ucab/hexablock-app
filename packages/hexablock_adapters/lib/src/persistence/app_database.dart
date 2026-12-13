import 'package:drift/drift.dart';

/// Local SQLite database for progress, pending sync marks, saved games,
/// last-played state, downloaded levels and the level sync cursor
/// (ADR-0007, ADR-0009, ADR-0012).
///
/// Plain Dart that runs on every platform: it receives its [QueryExecutor], so
/// integration tests pass `NativeDatabase.memory()` (C-24a) and the app passes
/// the executor its platform opens (ADR-0007).
class AppDatabase extends GeneratedDatabase {
  /// Opens the database over [executor].
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 3;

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
      await _createSavedGameTables();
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
    // One transaction: an app closed halfway keeps its old tables whole and
    // the next start repeats the upgrade.
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) {
        await customStatement(
          "ALTER TABLE saved_games ADD COLUMN level_id TEXT NOT NULL DEFAULT ''",
        );
      }
      if (from < 3) {
        await _giveSavedGamesToTheGuest();
      }
    }),
  );

  Future<void> _createSavedGameTables() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS saved_games (
        owner_id TEXT NOT NULL,
        game_id TEXT NOT NULL,
        level_id TEXT NOT NULL DEFAULT '',
        payload TEXT NOT NULL,
        PRIMARY KEY (owner_id, game_id)
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS last_played (
        owner_id TEXT NOT NULL PRIMARY KEY,
        game_id TEXT NOT NULL,
        level_id TEXT NOT NULL
      )
    ''');
  }

  /// Version 3 adds the owner to the key of both tables (ADR-0009 §6).
  ///
  /// Earlier versions did not record who played, so their rows go to the guest
  /// (owner key `''`): no account sees a game that may not be its own. SQLite
  /// cannot change a primary key, so the rows move to new tables.
  Future<void> _giveSavedGamesToTheGuest() async {
    await customStatement('ALTER TABLE saved_games RENAME TO saved_games_v2');
    await customStatement('ALTER TABLE last_played RENAME TO last_played_v2');
    await _createSavedGameTables();
    await customStatement(
      'INSERT INTO saved_games (owner_id, game_id, level_id, payload) '
      "SELECT '', game_id, level_id, payload FROM saved_games_v2",
    );
    await customStatement(
      'INSERT INTO last_played (owner_id, game_id, level_id) '
      "SELECT '', game_id, level_id FROM last_played_v2",
    );
    await customStatement('DROP TABLE saved_games_v2');
    await customStatement('DROP TABLE last_played_v2');
  }
}
