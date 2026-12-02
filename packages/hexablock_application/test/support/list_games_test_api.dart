import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

/// Testing API of [ListGamesUseCase] (AGENTS.md §5), with test games that
/// belong to no real variant.
class ListGamesTestApi {
  final VariantRegistry _registry = VariantRegistry();
  List<GameSummary> _games = const [];

  /// Registers one test game per id, in order; the first is level-based.
  ListGamesTestApi givenRegisteredGames(List<String> ids) {
    for (final (i, id) in ids.indexed) {
      _registry.register(TestGame(id, hasLevels: i == 0));
    }
    return this;
  }

  /// The home screen asks for the games.
  Future<void> whenTheHomeScreenListsTheGames() async {
    _games = await CatalogService(_registry).listGames();
  }

  /// Registering [id] again.
  void whenTheSameGameIsRegisteredAgain(String id) =>
      _registry.register(TestGame(id));

  /// The games come in [ids] order, with their name keys.
  void thenTheGamesAre(List<String> ids) {
    expect(_games.map((g) => g.gameId), ids);
    expect(_games.map((g) => g.nameKey), [for (final id in ids) 'name.$id']);
    expect(_games.first.hasLevels, isTrue);
  }
}

/// A game module that belongs to no real variant.
class TestGame implements VariantModule {
  /// Creates the module.
  TestGame(this.gameId, {this.hasLevels = false});

  @override
  final String gameId;

  @override
  final bool hasLevels;

  @override
  String get nameKey => 'name.$gameId';

  @override
  String get rulesKey => 'rules.$gameId';
}
