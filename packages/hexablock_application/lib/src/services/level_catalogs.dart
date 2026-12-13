import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/output/level_repository.dart';

/// The levels of a game as the player sees them: the bundled ones and what was
/// downloaded since (FR-14, ADR-0012).
class LevelCatalogs {
  /// Creates the service over [levels].
  LevelCatalogs(ILevelRepository levels) : _levels = levels;

  final ILevelRepository _levels;

  /// The catalog of [gameId].
  Future<LevelCatalog> of(String gameId) async =>
      (await _levels.bundled(gameId))
          .mergedWith(await _levels.downloaded(gameId));
}
