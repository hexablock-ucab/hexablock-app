import '../ports/input/list_games_use_case.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../services/current_player.dart';
import '../session/game_summary.dart';
import '../variants/variant_registry.dart';

/// The registered games in registration order (FR-01, FR-08, FR-19, C-22).
class ListGamesUseCase implements IListGamesUseCase {
  /// A use case over [registry], optionally wired with [progress],
  /// [savedGames] and [player].
  ListGamesUseCase(
    VariantRegistry registry, {
    this._progress,
    this._savedGames,
    this._player,
  }) : _registry = registry;

  final VariantRegistry _registry;
  final IProgressRepository? _progress;
  final ISavedGameRepository? _savedGames;
  final CurrentPlayer? _player;

  @override
  Future<List<GameSummary>> execute() async {
    final owner = _player == null ? null : await _player.owner();
    final hasLast =
        _savedGames != null &&
        owner != null &&
        await _savedGames.hasLastPlayed(owner);
    final last = hasLast ? await _savedGames.lastPlayed(owner) : null;

    final summaries = <GameSummary>[];
    for (final module in _registry.all()) {
      var hasBest = false;
      var best = const <String, int>{};
      if (_progress != null && owner != null) {
        if (module.hasLevels) {
          final records = await _progress.allOf(owner, module.gameId);
          if (records.isNotEmpty) {
            hasBest = true;
            var totalStars = 0;
            for (final record in records) {
              totalStars += record.best.stats['stars'] ?? 0;
            }
            best = Map.unmodifiable({'stars': totalStars});
          }
        } else if (await _progress.hasBest(owner, module.gameId, '')) {
          hasBest = true;
          best = (await _progress.bestOf(owner, module.gameId, '')).best.stats;
        }
      }
      final hasSaved =
          _savedGames != null &&
          owner != null &&
          module.savesGames &&
          await _savedGames.hasSaved(owner, module.gameId);
      final savedLevelId = hasSaved
          ? (await _savedGames.load(owner, module.gameId)).levelId
          : '';
      final isLastPlayed = last != null && last.gameId == module.gameId;

      summaries.add(
        GameSummary(
          module.gameId,
          module.nameKey,
          module.rulesKey,
          module.hasLevels,
          hasBest,
          best,
          hasSaved,
          isLastPlayed,
          savedLevelId,
        ),
      );
    }
    return List.unmodifiable(summaries);
  }
}
