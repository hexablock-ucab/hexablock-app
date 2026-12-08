import 'package:drift/drift.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'app_database.dart';
import 'progress_dto.dart';
import 'progress_row_mapper.dart';

/// Drift SQLite implementation of [IProgressRepository] (ADR-0007, ADR-0009,
/// ADR-0012, FR-08, RANK-1).
///
/// Enforces "never worsen" semantics on [save]: if a stored record already
/// exists for the same `(owner, gameId, levelId)` and the incoming result is
/// not strictly better under the variant's RANK-1 order, the stored best is
/// preserved untouched. The order is the one of the variant's module, which
/// takes it from the variant's progress model in the engine.
class DriftProgressRepository implements IProgressRepository {
  /// Creates the repository over [database] and [mapper]; [variants] gives
  /// the RANK-1 order of each game for [save].
  DriftProgressRepository(
    AppDatabase database,
    ProgressRowMapper mapper, {
    required VariantRegistry variants,
  }) : _database = database,
       _mapper = mapper,
       _variants = variants;

  final AppDatabase _database;
  final ProgressRowMapper _mapper;
  final VariantRegistry _variants;

  @override
  Future<bool> hasBest(
    ProgressOwner owner,
    String gameId,
    String levelId,
  ) async {
    final rows = await _database
        .customSelect(
          'SELECT 1 FROM progress '
          'WHERE owner_id = ? AND game_id = ? AND level_id = ? LIMIT 1',
          variables: [
            Variable.withString(ProgressRowMapper.ownerKey(owner)),
            Variable.withString(gameId),
            Variable.withString(levelId),
          ],
        )
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<ProgressRecord> bestOf(
    ProgressOwner owner,
    String gameId,
    String levelId,
  ) async {
    final row = await _database
        .customSelect(
          'SELECT owner_id, game_id, level_id, stats, achieved_at '
          'FROM progress '
          'WHERE owner_id = ? AND game_id = ? AND level_id = ? LIMIT 1',
          variables: [
            Variable.withString(ProgressRowMapper.ownerKey(owner)),
            Variable.withString(gameId),
            Variable.withString(levelId),
          ],
        )
        .getSingleOrNull();
    if (row == null) {
      throw StateError(
        'no best stored for "$gameId" / "$levelId" '
        '(${ProgressRowMapper.ownerKey(owner)})',
      );
    }
    return _rowToRecord(row);
  }

  @override
  Future<List<ProgressRecord>> allOf(ProgressOwner owner, String gameId) async {
    final rows = await _database
        .customSelect(
          'SELECT owner_id, game_id, level_id, stats, achieved_at '
          'FROM progress '
          'WHERE owner_id = ? AND game_id = ? '
          'ORDER BY level_id ASC',
          variables: [
            Variable.withString(ProgressRowMapper.ownerKey(owner)),
            Variable.withString(gameId),
          ],
        )
        .get();
    return List.unmodifiable([for (final row in rows) _rowToRecord(row)]);
  }

  @override
  Future<void> save(ProgressOwner owner, ProgressRecord record) async {
    final dto = _mapper.toDto(owner, record);
    await _database.transaction(() async {
      final existing = await _database
          .customSelect(
            'SELECT owner_id, game_id, level_id, stats, achieved_at '
            'FROM progress '
            'WHERE owner_id = ? AND game_id = ? AND level_id = ? LIMIT 1',
            variables: [
              Variable.withString(dto.ownerId),
              Variable.withString(dto.gameId),
              Variable.withString(dto.levelId),
            ],
          )
          .getSingleOrNull();
      if (existing != null) {
        final stored = _rowToRecord(existing);
        if (!_improves(record.gameId, record.best, stored.best)) {
          return;
        }
      }
      await _database.customStatement(
        'INSERT OR REPLACE INTO progress '
        '(owner_id, game_id, level_id, stats, achieved_at) '
        'VALUES (?, ?, ?, ?, ?)',
        [dto.ownerId, dto.gameId, dto.levelId, dto.stats, dto.achievedAt],
      );
      await _database.customStatement(
        'INSERT OR IGNORE INTO pending_sync (owner_id, game_id) VALUES (?, ?)',
        [dto.ownerId, dto.gameId],
      );
    });
  }

  @override
  Future<void> replaceAll(
    ProgressOwner owner,
    String gameId,
    List<ProgressRecord> records,
  ) async {
    final ownerId = ProgressRowMapper.ownerKey(owner);
    final dtos = [for (final record in records) _mapper.toDto(owner, record)];
    await _database.transaction(() async {
      await _database.customStatement(
        'DELETE FROM progress WHERE owner_id = ? AND game_id = ?',
        [ownerId, gameId],
      );
      for (final dto in dtos) {
        await _database.customStatement(
          'INSERT OR REPLACE INTO progress '
          '(owner_id, game_id, level_id, stats, achieved_at) '
          'VALUES (?, ?, ?, ?, ?)',
          [dto.ownerId, dto.gameId, dto.levelId, dto.stats, dto.achievedAt],
        );
      }
    });
  }

  @override
  Future<void> discardAll(ProgressOwner owner, String gameId) async {
    final ownerId = ProgressRowMapper.ownerKey(owner);
    await _database.transaction(() async {
      await _database.customStatement(
        'DELETE FROM progress WHERE owner_id = ? AND game_id = ?',
        [ownerId, gameId],
      );
      await _database.customStatement(
        'DELETE FROM pending_sync WHERE owner_id = ? AND game_id = ?',
        [ownerId, gameId],
      );
    });
  }

  @override
  Future<List<String>> pendingGames(ProgressOwner owner) async {
    final rows = await _database
        .customSelect(
          'SELECT game_id FROM pending_sync '
          'WHERE owner_id = ? ORDER BY game_id ASC',
          variables: [Variable.withString(ProgressRowMapper.ownerKey(owner))],
        )
        .get();
    return List.unmodifiable([
      for (final row in rows) row.read<String>('game_id'),
    ]);
  }

  @override
  Future<void> clearPending(ProgressOwner owner, String gameId) async {
    await _database.customStatement(
      'DELETE FROM pending_sync WHERE owner_id = ? AND game_id = ?',
      [ProgressRowMapper.ownerKey(owner), gameId],
    );
  }

  ProgressRecord _rowToRecord(QueryRow row) => _mapper.toRecord(
    ProgressDto(
      ownerId: row.read<String>('owner_id'),
      gameId: row.read<String>('game_id'),
      levelId: row.read<String>('level_id'),
      stats: row.read<String>('stats'),
      achievedAt: row.read<String>('achieved_at'),
    ),
  );

  bool _improves(String gameId, GameResult candidate, GameResult best) =>
      _variants.moduleFor(gameId).isBetter(candidate, best);
}
