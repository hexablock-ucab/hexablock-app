import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

void main() {
  test('should_show_one_card_per_game_when_the_home_screen_loads', () async {
    final registry = VariantRegistry()
      ..register(_TestGame('game-a'))
      ..register(_TestGame('game-b'));
    final home = HomeViewModel(CatalogService(registry));

    await home.load();

    expect(home.games.map((g) => g.gameId), ['game-a', 'game-b']);
  });
}

class _TestGame implements VariantModule {
  _TestGame(this.gameId);

  @override
  final String gameId;

  @override
  bool get hasLevels => false;

  @override
  String get nameKey => 'name.$gameId';

  @override
  String get rulesKey => 'rules.$gameId';
}
