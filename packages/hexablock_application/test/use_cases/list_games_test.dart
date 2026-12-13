import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/in_memory_ports.dart';
import '../support/progress_mother.dart';

class _TestGame implements IVariantModule {
  _TestGame(this._gameId, {this.hasLevels = false, this.savesGames = false});

  final String _gameId;

  @override
  final bool hasLevels;

  @override
  final bool savesGames;

  @override
  String get gameId => _gameId;

  @override
  String get nameKey => 'name.$_gameId';

  @override
  String get rulesKey => 'rules.$_gameId';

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

void main() {
  test(
    'should_list_the_games_in_registration_order_when_the_home_screen_opens',
    () async {
      final registry = VariantRegistry()
        ..register(_TestGame('game-b', hasLevels: true))
        ..register(_TestGame('game-a'));

      final games = await ListGamesUseCase(
        registry,
        progress: InMemoryProgressRepository(),
        savedGames: InMemorySavedGameRepository(),
        player: CurrentPlayer(
          InMemorySessionStore(),
          FakeClock(DateTime.utc(2026, 12, 8)),
        ),
      ).execute();

      expect(games.map((g) => g.gameId), ['game-b', 'game-a']);
      expect(games.map((g) => g.nameKey), ['name.game-b', 'name.game-a']);
      expect(games.map((g) => g.rulesKey), ['rules.game-b', 'rules.game-a']);
      expect(games.map((g) => g.hasLevels), [true, false]);
      expect(games.every((g) => !g.hasBest && !g.hasSavedGame), isTrue);
      expect(games.every((g) => !g.isLastPlayed && g.headline == 0), isTrue);
    },
  );

  test('should_include_best_progress_saved_state_and_last_played_when_repositories_are_wired', () async {
    final registry = VariantRegistry()
      ..register(_TestGame('hexa-fit', hasLevels: true, savesGames: true))
      ..register(_TestGame('hexa-lines', savesGames: true));
    final progress = InMemoryProgressRepository();
    final savedGames = InMemorySavedGameRepository();
    final player = CurrentPlayer(InMemorySessionStore(), FakeClock());
    final guest = ProgressOwner.guest();
    await progress.save(
      guest,
      ProgressMother.levelStars('hexa-fit', 'hexa-fit-001', 3),
    );
    await progress.save(
      guest,
      ProgressMother.levelStars('hexa-fit', 'hexa-fit-002', 2),
    );
    await progress.save(guest, ProgressMother.endlessScore('hexa-lines', 420));
    await savedGames.save(guest, (
      gameId: 'hexa-fit',
      levelId: 'hexa-fit-002',
      payload: 'fit-state',
    ));
    await savedGames.save(guest, (
      gameId: 'hexa-lines',
      levelId: '',
      payload: 'state-1',
    ));
    await savedGames.rememberLastPlayed(guest, (
      gameId: 'hexa-lines',
      levelId: '',
    ));

    final games = await ListGamesUseCase(
      registry,
      progress: progress,
      savedGames: savedGames,
      player: player,
    ).execute();

    expect(games[0].hasBest, isTrue);
    expect(games[0].headline, 5);
    expect(games[0].hasSavedGame, isTrue);
    expect(games[0].savedLevelId, 'hexa-fit-002');
    expect(games[0].isLastPlayed, isFalse);
    expect(games[1].hasBest, isTrue);
    expect(games[1].headline, 420);
    expect(games[1].hasSavedGame, isTrue);
    expect(games[1].savedLevelId, '');
    expect(games[1].isLastPlayed, isTrue);
  });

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
  });

  test('should_refuse_to_find_a_module_when_the_game_is_not_registered', () {
    final registry = VariantRegistry()..register(_TestGame('game-a'));

    void attempt() => registry.moduleFor('game-z');

    expect(attempt, throwsStateError);
  });
}
