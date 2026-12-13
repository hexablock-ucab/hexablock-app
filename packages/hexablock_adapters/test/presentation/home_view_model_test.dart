import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

void main() {
  test('should_show_one_card_per_game_when_the_home_screen_loads', () async {
    final registry = VariantRegistry()
      ..register(_TestGame('game-a'))
      ..register(_TestGame('game-b'));
    final home = HomeViewModel(ListGamesUseCase(registry));
    var redraws = 0;
    home.addListener(() => redraws++);

    await home.load();

    expect(home.games.map((g) => g.gameId), ['game-a', 'game-b']);
    expect(home.canContinue, isFalse);
    expect(redraws, 1);
  });
}

class _TestGame implements IVariantModule {
  _TestGame(this._gameId);

  final String _gameId;

  @override
  String get gameId => _gameId;

  @override
  bool get hasLevels => false;

  @override
  String get nameKey => 'name.$_gameId';

  @override
  String get rulesKey => 'rules.$_gameId';

  @override
  bool get savesGames => false;

  @override
  IPlayableSession startSession(String levelDocument, int seed) =>
      throw UnimplementedError();

  @override
  IPlayableSession resumeSession(
    SavedGame saved, [
    String levelDocument = '',
  ]) => throw UnimplementedError();

  @override
  bool checkLevel(String document) => false;

  @override
  int headlineOf(List<GameResult> records) => hasLevels
      ? records.fold(0, (sum, record) => sum + record.stats.stars)
      : records.first.stats.score;

  @override
  bool isBetter(GameResult candidate, GameResult best) => false;
}
