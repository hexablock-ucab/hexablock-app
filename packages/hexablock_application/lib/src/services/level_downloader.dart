import '../ports/output/level_gateway.dart';
import '../ports/output/level_repository.dart';
import '../session/level_document.dart';
import '../variants/variant_registry.dart';

/// Downloads the levels published since the last download (FR-14, C-22).
class LevelDownloader {
  /// Creates the downloader.
  LevelDownloader(
    ILevelRepository levels,
    ILevelGateway gateway,
    VariantRegistry registry,
  ) : _levels = levels,
      _gateway = gateway,
      _registry = registry;

  final ILevelRepository _levels;
  final ILevelGateway _gateway;
  final VariantRegistry _registry;

  /// Stores the new levels their variant accepts and keeps the cursor of the
  /// server for the next download.
  Future<void> download() async {
    final cursor = await _levels.syncCursor();
    final page = await _gateway.fetchSince(cursor);
    final valid = <LevelDocument>[
      for (final doc in page.levels)
        if (_registry.has(doc.header.gameId) &&
            _registry.moduleFor(doc.header.gameId).checkLevel(doc.document))
          doc,
    ];
    if (valid.isNotEmpty) {
      await _levels.store(valid);
    }
    await _levels.keepSyncCursor(page.syncedAt);
  }
}
