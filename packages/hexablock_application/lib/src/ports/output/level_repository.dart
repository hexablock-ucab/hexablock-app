import 'package:hexablock_engine/hexablock_engine.dart';

import '../../session/level_document.dart';

/// Bundled and downloaded level definitions and the sync cursor (FR-04,
/// FR-14, ADR-0012).
abstract interface class ILevelRepository {
  /// The catalog of bundled levels for [gameId].
  Future<LevelCatalog> bundled(String gameId);

  /// The catalog of downloaded levels for [gameId].
  Future<LevelCatalog> downloaded(String gameId);

  /// The raw document of [header] (the winning version from the merged catalog).
  Future<String> documentOf(LevelHeader header);

  /// Stores downloaded [levels].
  Future<void> store(List<LevelDocument> levels);

  /// The timestamp of the last level sync, or null before the first sync.
  Future<DateTime?> syncCursor();

  /// Remembers [at] as the last level sync timestamp.
  Future<void> keepSyncCursor(DateTime at);
}
