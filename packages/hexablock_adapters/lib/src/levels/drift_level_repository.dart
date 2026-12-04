import 'package:drift/drift.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../persistence/app_database.dart';
import 'asset_reader.dart';
import 'level_mapper.dart';

/// Bundled level assets (via [IAssetReader]) and downloaded level definitions
/// in [AppDatabase], plus the level sync cursor (ADR-0007, ADR-0012, FR-04,
/// FR-14).
class DriftLevelRepository implements ILevelRepository {
  /// Creates the repository over [assets], [database] and [mapper].
  ///
  /// [bundledPaths] overrides the default asset paths per game id (useful in
  /// tests and when adding a fifth level-based variant).
  DriftLevelRepository(
    IAssetReader assets,
    AppDatabase database,
    LevelMapper mapper, {
    Map<String, List<String>>? bundledPaths,
  }) : _assets = assets,
       _database = database,
       _mapper = mapper,
       _bundledPaths = Map.unmodifiable({
         for (final entry in (bundledPaths ?? defaultBundledPaths).entries)
           entry.key: List<String>.unmodifiable(entry.value),
       });

  static const String _syncCursorKey = 'levels.sync_cursor';

  /// Default bundled level asset paths shipped with the app (FR-04).
  static final Map<String, List<String>> defaultBundledPaths = Map.unmodifiable(
    {
      'hexa-fit': _numberedPaths('hexa-fit', 15),
      'hexa-sort': _numberedPaths('hexa-sort', 10),
    },
  );

  final IAssetReader _assets;
  final AppDatabase _database;
  final LevelMapper _mapper;
  final Map<String, List<String>> _bundledPaths;

  @override
  Future<LevelCatalog> bundled(String gameId) async {
    final paths = _bundledPaths[gameId] ?? const <String>[];
    final texts = await Future.wait([
      for (final path in paths) _assets.readText(path),
    ]);
    final headers = [
      for (final text in texts) _mapper.toHeader(_mapper.parse(text)),
    ];
    return LevelCatalog(gameId, headers);
  }

  @override
  Future<LevelCatalog> downloaded(String gameId) async {
    final rows = await _database
        .customSelect(
          'SELECT level_id, game_id, number, version, difficulty '
          'FROM downloaded_levels '
          'WHERE game_id = ? '
          'ORDER BY number ASC, version DESC',
          variables: [Variable.withString(gameId)],
        )
        .get();
    final latestById = <String, LevelHeader>{};
    for (final row in rows) {
      final header = LevelHeader(
        id: row.read<String>('level_id'),
        gameId: row.read<String>('game_id'),
        number: row.read<int>('number'),
        version: row.read<int>('version'),
        difficulty: row.read<int>('difficulty'),
      );
      final kept = latestById[header.id];
      if (kept == null || header.isNewerThan(kept)) {
        latestById[header.id] = header;
      }
    }
    return LevelCatalog(gameId, latestById.values.toList());
  }

  @override
  Future<String> documentOf(LevelHeader header) async {
    final row = await _database
        .customSelect(
          'SELECT document FROM downloaded_levels '
          'WHERE level_id = ? AND version = ? LIMIT 1',
          variables: [
            Variable.withString(header.id),
            Variable.withInt(header.version),
          ],
        )
        .getSingleOrNull();
    if (row != null) {
      return row.read<String>('document');
    }

    final paths = _bundledPaths[header.gameId] ?? const <String>[];
    for (final path in paths) {
      final text = await _assets.readText(path);
      final parsed = _mapper.toHeader(_mapper.parse(text));
      if (parsed.id == header.id && parsed.version == header.version) {
        return text;
      }
    }
    throw StateError(
      'level document for "${header.id}" v${header.version} was not found',
    );
  }

  @override
  Future<void> store(List<LevelDocument> levels) async {
    await _database.transaction(() async {
      for (final level in levels) {
        final header = level.header;
        await _database.customStatement(
          'INSERT OR REPLACE INTO downloaded_levels '
          '(level_id, game_id, number, version, difficulty, document) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [
            header.id,
            header.gameId,
            header.number,
            header.version,
            header.difficulty,
            level.document,
          ],
        );
      }
    });
  }

  @override
  Future<DateTime?> syncCursor() async {
    final row = await _database
        .customSelect(
          'SELECT value FROM sync_state WHERE key = ? LIMIT 1',
          variables: [Variable.withString(_syncCursorKey)],
        )
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    final parsed = DateTime.parse(row.read<String>('value'));
    return parsed.isUtc ? parsed : parsed.toUtc();
  }

  @override
  Future<void> keepSyncCursor(DateTime at) async {
    if (!at.isUtc) {
      throw InvalidValueError(
        'sync cursor $at must be in UTC',
        'sync-cursor-utc',
      );
    }
    await _database.customStatement(
      'INSERT OR REPLACE INTO sync_state (key, value) VALUES (?, ?)',
      [_syncCursorKey, at.toIso8601String()],
    );
  }

  static List<String> _numberedPaths(String gameId, int count) => [
    for (var i = 1; i <= count; i++)
      'assets/levels/$gameId/$gameId-${i.toString().padLeft(3, '0')}.json',
  ];
}
