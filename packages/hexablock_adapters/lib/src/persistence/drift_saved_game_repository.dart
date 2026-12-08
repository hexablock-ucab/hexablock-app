import 'package:drift/drift.dart';
import 'package:hexablock_application/hexablock_application.dart';

import 'app_database.dart';

/// Drift SQLite implementation of [ISavedGameRepository] (ADR-0007, ADR-0012,
/// FR-16, FR-19).
class DriftSavedGameRepository implements ISavedGameRepository {
  /// Creates the repository over [database].
  DriftSavedGameRepository(AppDatabase database) : _database = database;

  final AppDatabase _database;

  @override
  Future<void> save(SavedGame game) async {
    await _database.customStatement(
      'INSERT OR REPLACE INTO saved_games (game_id, level_id, payload) '
      'VALUES (?, ?, ?)',
      [game.gameId, game.levelId, game.payload],
    );
  }

  @override
  Future<bool> hasSaved(String gameId) async {
    final rows = await _database
        .customSelect(
          'SELECT 1 FROM saved_games WHERE game_id = ? LIMIT 1',
          variables: [Variable.withString(gameId)],
        )
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<SavedGame> load(String gameId) async {
    final row = await _database
        .customSelect(
          'SELECT game_id, level_id, payload FROM saved_games '
          'WHERE game_id = ? LIMIT 1',
          variables: [Variable.withString(gameId)],
        )
        .getSingleOrNull();
    if (row == null) {
      throw StateError('no saved game stored for "$gameId"');
    }
    return (
      gameId: row.read<String>('game_id'),
      levelId: row.read<String>('level_id'),
      payload: row.read<String>('payload'),
    );
  }

  @override
  Future<void> discard(String gameId) async {
    await _database.customStatement(
      'DELETE FROM saved_games WHERE game_id = ?',
      [gameId],
    );
  }

  @override
  Future<void> rememberLastPlayed(LastPlayed game) async {
    await _database.customStatement(
      'INSERT OR REPLACE INTO last_played (slot, game_id, level_id) '
      'VALUES (1, ?, ?)',
      [game.gameId, game.levelId],
    );
  }

  @override
  Future<bool> hasLastPlayed() async {
    final rows = await _database
        .customSelect('SELECT 1 FROM last_played WHERE slot = 1 LIMIT 1')
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<LastPlayed> lastPlayed() async {
    final row = await _database
        .customSelect(
          'SELECT game_id, level_id FROM last_played WHERE slot = 1 LIMIT 1',
        )
        .getSingleOrNull();
    if (row == null) {
      throw StateError('no game has been played yet');
    }
    return (
      gameId: row.read<String>('game_id'),
      levelId: row.read<String>('level_id'),
    );
  }
}
