import '../ports/input/list_levels_use_case.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../services/current_player.dart';
import '../session/level_summary.dart';

/// Lists the merged levels of a level-based game with unlock state, best
/// results and saved-game indicator for the current player (FR-02, FR-14,
/// FR-16, LEVEL-1, C-22).
class ListLevelsUseCase implements IListLevelsUseCase {
  /// Creates the use case over [levels], [progress], [player] and optional
  /// [savedGames].
  ListLevelsUseCase(
    ILevelRepository levels,
    IProgressRepository progress,
    CurrentPlayer player, {
    ISavedGameRepository? savedGames,
  }) : _levels = levels,
       _progress = progress,
       _player = player,
       _savedGames = savedGames;

  final ILevelRepository _levels;
  final IProgressRepository _progress;
  final CurrentPlayer _player;
  final ISavedGameRepository? _savedGames;

  @override
  Future<List<LevelSummary>> execute(String gameId) async {
    final bundled = await _levels.bundled(gameId);
    final downloaded = await _levels.downloaded(gameId);
    final catalog = bundled.mergedWith(downloaded);

    final owner = await _player.owner();
    final records = await _progress.allOf(owner, gameId);
    final byLevel = {for (final record in records) record.levelId: record.best};
    final completed = byLevel.keys.toSet();
    final savedLevelId =
        _savedGames != null && await _savedGames.hasSaved(gameId)
        ? (await _savedGames.load(gameId)).levelId
        : '';

    return List.unmodifiable([
      for (final header in catalog.inOrder)
        LevelSummary(
          header.id,
          header.number,
          header.difficulty,
          catalog.isUnlocked(header.id, completed),
          byLevel.containsKey(header.id),
          byLevel[header.id]?.stats ?? const {},
          header.id == savedLevelId,
        ),
    ]);
  }
}
