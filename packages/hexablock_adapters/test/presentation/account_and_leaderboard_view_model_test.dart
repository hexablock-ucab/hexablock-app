import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

void main() {
  group('AccountViewModel', () {
    test(
      'should_say_there_were_too_many_attempts_when_signing_in_is_limited',
      () async {
        final signIn = _StubSignIn()
          ..error = RemoteError(
            RemoteErrorKind.tooManyRequests,
            'TOO_MANY_REQUESTS',
            'Too many requests',
          );
        final vm = AccountViewModel(
          _StubRegister(),
          signIn,
          _StubSignOut(),
          _StubGetAccount(),
          sync: _StubSync(),
        );

        await vm.submitSignIn(
          'player@example.com',
          'correct horse battery staple',
        );

        expect(vm.generalErrorKey, 'accountTooManyAttempts');
      },
    );

    test('should_validate_credentials_and_map_remote_errors_when_registering_and_signing_in', () async {
      final register = _StubRegister();
      final signIn = _StubSignIn();
      final signOut = _StubSignOut();
      final getAccount = _StubGetAccount();
      final sync = _StubSync();
      final vm = AccountViewModel(
        register,
        signIn,
        signOut,
        getAccount,
        sync: sync,
      );

      // Short password fails locally without hitting gateway.
      final shortOk = await vm.submitRegister(
        'alice@example.com',
        'alice',
        'short',
      );
      expect(shortOk, isFalse);
      expect(vm.passwordErrorKey, 'accountPasswordLength');

      // 409 EMAIL_TAKEN maps to emailErrorKey.
      register.error = RemoteError(
        RemoteErrorKind.emailTaken,
        'EMAIL_TAKEN',
        'Email exists',
      );
      final conflictOk = await vm.submitRegister(
        'alice@example.com',
        'alice',
        'correct horse battery staple',
      );
      expect(conflictOk, isFalse);
      expect(vm.emailErrorKey, 'accountEmailTaken');

      // Successful sign-in updates account view.
      signIn.next = const AccountView(true, 'alice');
      final signedIn = await vm.submitSignIn(
        'alice@example.com',
        'correct horse battery staple',
      );
      expect(signedIn, isTrue);
      expect(vm.account.isSignedIn, isTrue);
      expect(vm.account.username, 'alice');

      // Sign out clears account view.
      await vm.submitSignOut();
      expect(vm.account.isSignedIn, isFalse);
      expect(signOut.called, isTrue);
    });
  });

  group('LeaderboardViewModel', () {
    test(
      'should_say_since_when_the_ranking_is_and_refresh_it_when_back_online',
      () async {
        final leaderboard = _StubGetLeaderboard()
          ..staleSince = DateTime.utc(2026, 12, 13, 9, 30);
        final vm = LeaderboardViewModel(
          leaderboard,
          gameId: 'hexa-lines',
          listLevels: _StubListLevels(),
        );
        await vm.selectGame('hexa-lines', hasLevels: false);

        expect(vm.isStale, isTrue);
        expect(vm.loadedAt, DateTime.utc(2026, 12, 13, 9, 30));
        expect(vm.isOffline, isFalse);

        leaderboard.staleSince = null;
        await vm.refreshIfOutdated();

        expect(vm.isStale, isFalse);
      },
    );

    test('should_switch_games_scopes_and_levels_and_handle_offline_when_loading_leaderboard', () async {
      final leaderboard = _StubGetLeaderboard();
      final listLevels = _StubListLevels();
      final vm = LeaderboardViewModel(
        leaderboard,
        gameId: 'hexa-lines',
        listLevels: listLevels,
        pageSize: 2,
      );

      leaderboard.next = [
        LeaderboardEntry(
          1,
          'u-1',
          'andrea',
          0,
          3,
          0,
          9,
          38,
          DateTime.utc(2026, 12, 1),
          false,
        ),
        LeaderboardEntry(
          2,
          'u-2',
          'valen',
          0,
          2,
          0,
          14,
          80,
          DateTime.utc(2026, 12, 2),
          true,
        ),
      ];

      await vm.selectGame('hexa-fit', hasLevels: true);

      expect(vm.byLevel, isTrue);
      expect(vm.levelId, 'hexa-fit-001');
      expect(vm.entries.length, 2);
      expect(vm.myEntry?.username, 'valen');
      expect(vm.hasMore, isTrue);

      await vm.selectScope(byLevel: false);
      expect(vm.byLevel, isFalse);
      expect(vm.levelId, isEmpty);

      leaderboard.error = RemoteError(
        RemoteErrorKind.offline,
        'OFFLINE',
        'No connection',
      );
      await vm.retry();
      expect(vm.isOffline, isTrue);
      expect(vm.entries, isEmpty);
    });

    test(
      'should_keep_the_selected_ranking_when_an_earlier_answer_arrives_late',
      () async {
        final leaderboard = _HeldLeaderboard();
        final vm = LeaderboardViewModel(
          leaderboard,
          gameId: 'hexa-lines',
          listLevels: _StubListLevels(),
        );
        final first = vm.selectGame('hexa-lines', hasLevels: false);
        final second = vm.selectGame('hexa-merge', hasLevels: false);
        leaderboard.answer('hexa-merge', 'merge-player');
        await second;

        leaderboard.answer('hexa-lines', 'lines-player');
        await first;

        expect(vm.gameId, 'hexa-merge');
        expect(vm.entries.single.username, 'merge-player');
      },
    );
  });
}

class _StubRegister implements IRegisterUseCase {
  RemoteError? error;
  AccountView next = const AccountView(true, 'alice');
  @override
  Future<AccountView> execute(Credentials credentials) async {
    if (error != null) {
      throw error!;
    }
    return next;
  }
}

class _StubSignIn implements ISignInUseCase {
  RemoteError? error;
  AccountView next = const AccountView(true, 'alice');
  @override
  Future<AccountView> execute(Credentials credentials) async {
    if (error != null) {
      throw error!;
    }
    return next;
  }
}

class _StubSignOut implements ISignOutUseCase {
  bool called = false;
  @override
  Future<void> execute() async => called = true;
}

class _StubGetAccount implements IGetAccountUseCase {
  AccountView next = const AccountView.signedOut();
  @override
  Future<AccountView> execute() async => next;
}

class _StubSync implements ISyncWithServerUseCase {
  SyncStatus next = SyncStatus.synced;
  @override
  Future<SyncStatus> execute({bool includeAllGames = false}) async => next;
}

class _StubGetLeaderboard implements IGetLeaderboardUseCase {
  List<LeaderboardEntry> next = const [];
  RemoteError? error;

  /// When set, the answer is the one remembered from this moment.
  DateTime? staleSince;
  @override
  Future<LeaderboardSnapshot> execute(
    String gameId,
    String levelId,
    int page,
  ) async {
    if (error != null) {
      throw error!;
    }
    return (
      entries: next,
      loadedAt: staleSince ?? DateTime.utc(2026, 12, 13),
      isStale: staleSince != null,
    );
  }
}

/// Answers each game when the test says so.
class _HeldLeaderboard implements IGetLeaderboardUseCase {
  final Map<String, Completer<LeaderboardSnapshot>> _pending = {};

  @override
  Future<LeaderboardSnapshot> execute(
    String gameId,
    String levelId,
    int page,
  ) => (_pending[gameId] = Completer()).future;

  void answer(String gameId, String username) => _pending[gameId]!.complete((
    loadedAt: DateTime.utc(2026, 12, 13),
    isStale: false,
    entries: [
      LeaderboardEntry(
        1,
        'u-1',
        username,
        10,
        0,
        0,
        0,
        0,
        DateTime.utc(2026, 12, 1),
        false,
      ),
    ],
  ));
}

class _StubListLevels implements IListLevelsUseCase {
  @override
  Future<List<LevelSummary>> execute(String gameId) async => [
    LevelSummary('$gameId-001', 1, 1, true, false, const {}),
    LevelSummary('$gameId-002', 2, 1, false, false, const {}),
  ];
}
