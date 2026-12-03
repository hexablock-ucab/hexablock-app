import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

class _TestGame implements IVariantModule {
  _TestGame(this._gameId, {this.hasLevels = false});

  final String _gameId;

  @override
  final bool hasLevels;

  @override
  String get gameId => _gameId;

  @override
  String get nameKey => 'name.$_gameId';

  @override
  String get rulesKey => 'rules.$_gameId';
}

void main() {
  test(
    'should_list_the_games_in_registration_order_when_the_home_screen_opens',
    () async {
      final registry = VariantRegistry()
        ..register(_TestGame('game-b', hasLevels: true))
        ..register(_TestGame('game-a'));

      final games = await ListGamesUseCase(registry).execute();

      expect(games.map((g) => g.gameId), ['game-b', 'game-a']);
      expect(games.map((g) => g.nameKey), ['name.game-b', 'name.game-a']);
      expect(games.map((g) => g.rulesKey), ['rules.game-b', 'rules.game-a']);
      expect(games.map((g) => g.hasLevels), [true, false]);
      expect(games.every((g) => !g.hasBest && !g.hasSavedGame), isTrue);
      expect(games.every((g) => !g.isLastPlayed && g.best.isEmpty), isTrue);
    },
  );

  test('should_refuse_the_game_when_it_is_registered_twice', () {
    final registry = VariantRegistry()..register(_TestGame('game-a'));

    void attempt() => registry.register(_TestGame('game-a'));

    expect(
      attempt,
      throwsA(
        isA<InvalidValueError>().having(
          (e) => e.check,
          'check',
          'variant-repeated',
        ),
      ),
    );
  });

  test('should_find_the_module_of_a_game_when_it_is_registered', () {
    final registry = VariantRegistry()..register(_TestGame('game-a'));

    final module = registry.moduleFor('game-a');

    expect(module.rulesKey, 'rules.game-a');
    expect(() => registry.moduleFor('game-z'), throwsStateError);
  });
}
