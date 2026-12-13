import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

void main() {
  test('should_show_one_card_per_game_when_the_home_screen_loads', () async {
    final home = HomeViewModel(
      _ListTwoGames(),
      sync: _Sync(),
      getAccount: _GetAccount(),
    );
    var redraws = 0;
    home.addListener(() => redraws++);

    await home.load(triggerSync: false);

    expect(home.games.map((g) => g.gameId), ['game-a', 'game-b']);
    expect(home.canContinue, isFalse);
    expect(redraws, 1);
  });
}

class _ListTwoGames implements IListGamesUseCase {
  @override
  Future<List<GameSummary>> execute() async => const [
    GameSummary('game-a', 'name.a', 'rules.a', false, false, 0, false, false),
    GameSummary('game-b', 'name.b', 'rules.b', false, false, 0, false, false),
  ];
}

class _Sync implements ISyncWithServerUseCase {
  @override
  Future<SyncStatus> execute({bool includeAllGames = false}) async =>
      SyncStatus.synced;
}

class _GetAccount implements IGetAccountUseCase {
  @override
  Future<AccountView> execute() async => const AccountView.signedOut();
}
