import '../ports/input/list_games_use_case.dart';
import '../session/game_summary.dart';
import '../variants/variant_registry.dart';

/// What there is to play (FR-01).
///
/// Task 0008 lists the games; the level select (E4) adds the levels, and
/// progress (E7) adds each game's best result and saved game.
class CatalogService implements ListGamesUseCase {
  /// Creates the service.
  CatalogService(this._registry);

  final VariantRegistry _registry;

  @override
  Future<List<GameSummary>> listGames() async => [
    for (final module in _registry.all())
      GameSummary(
        gameId: module.gameId,
        nameKey: module.nameKey,
        hasLevels: module.hasLevels,
      ),
  ];
}
