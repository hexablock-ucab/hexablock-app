import 'package:drift/drift.dart';
import 'package:hexablock_application/hexablock_application.dart';

import 'app_database.dart';
import 'progress_row_mapper.dart';

/// Drift SQLite implementation of [ISavedGameRepository] (ADR-0007, ADR-0009 §6,
/// ADR-0012, FR-16, FR-19).
///
/// Its rows carry the same owner key as the progress rows.
class DriftSavedGameRepository implements ISavedGameRepository {
  /// Creates the repository over [database].
  DriftSavedGameRepository(AppDatabase database) : _database = database;

  final AppDatabase _database;

  @override
  Future<void> save(ProgressOwner owner, SavedGame game) async {
    await _database.customStatement(
      'INSERT OR REPLACE INTO saved_games '
      '(owner_id, game_id, level_id, payload) VALUES (?, ?, ?, ?)',
      [
        ProgressRowMapper.ownerKey(owner),
        game.gameId,
        game.levelId,
        game.payload,
      ],
    );
  }

  @override
  Future<bool> hasSaved(ProgressOwner owner, String gameId) async {
    final rows = await _database
        .customSelect(
          'SELECT 1 FROM saved_games WHERE owner_id = ? AND game_id = ? LIMIT 1',
          variables: [
            Variable.withString(ProgressRowMapper.ownerKey(owner)),
            Variable.withString(gameId),
          ],
        )
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<SavedGame> load(ProgressOwner owner, String gameId) async {
    final row = await _database
        .customSelect(
          'SELECT game_id, level_id, payload FROM saved_games '
          'WHERE owner_id = ? AND game_id = ? LIMIT 1',
          variables: [
            Variable.withString(ProgressRowMapper.ownerKey(owner)),
            Variable.withString(gameId),
          ],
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
  Future<void> discard(ProgressOwner owner, String gameId) async {
    await _database.customStatement(
      'DELETE FROM saved_games WHERE owner_id = ? AND game_id = ?',
      [ProgressRowMapper.ownerKey(owner), gameId],
    );
  }

  @override
  Future<void> rememberLastPlayed(ProgressOwner owner, LastPlayed game) async {
    await _database.customStatement(
      'INSERT OR REPLACE INTO last_played (owner_id, game_id, level_id) '
      'VALUES (?, ?, ?)',
      [ProgressRowMapper.ownerKey(owner), game.gameId, game.levelId],
    );
  }

  @override
  Future<bool> hasLastPlayed(ProgressOwner owner) async {
    final rows = await _database
        .customSelect(
          'SELECT 1 FROM last_played WHERE owner_id = ? LIMIT 1',
          variables: [Variable.withString(ProgressRowMapper.ownerKey(owner))],
        )
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<LastPlayed> lastPlayed(ProgressOwner owner) async {
    final row = await _database
        .customSelect(
          'SELECT game_id, level_id FROM last_played '
          'WHERE owner_id = ? LIMIT 1',
          variables: [Variable.withString(ProgressRowMapper.ownerKey(owner))],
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
