import '../ports/input/list_games_use_case.dart';
import '../session/game_summary.dart';
import '../variants/variant_registry.dart';

/// The registered games in registration order (FR-01, C-22).
///
/// The best result, the saved game and the last game played (FR-08, FR-19)
/// come in with the progress and saved-game repositories; until then every
/// card says it has none.
class ListGamesUseCase implements IListGamesUseCase {
  /// A use case over [registry].
  ListGamesUseCase(VariantRegistry registry) : _registry = registry;

  final VariantRegistry _registry;

  @override
  Future<List<GameSummary>> execute() async => [
    for (final module in _registry.all())
      GameSummary(
        module.gameId,
        module.nameKey,
        module.rulesKey,
        module.hasLevels,
        false,
        const {},
        false,
        false,
      ),
  ];
}
