import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/in_memory_ports.dart';
import '../support/sync_and_account_test_api.dart';

void main() {
  group('Credentials', () {
    test('should_accept_passphrase_of_12_to_128_chars_when_registering', () {
      final credentials = Credentials.forRegistration(
        '  player@example.com ',
        'hexa_master',
        'correct horse battery staple',
      );

      expect(credentials.email, 'player@example.com');
      expect(credentials.username, 'hexa_master');
      expect(credentials.password, 'correct horse battery staple');
      expect(
        credentials.toString(),
        isNot(contains('correct horse battery staple')),
      );
    });

    test('should_reject_short_password_when_creating_credentials', () {
      expect(
        () => Credentials.forSignIn('player@example.com', 'short123456'),
        throwsA(
          isA<InvalidValueError>().having((e) => e.check, 'check', 'password'),
        ),
      );
    });

    test('should_reject_invalid_email_and_username_when_registering', () {
      expect(
        () => Credentials.forSignIn('not-an-email', 'correct horse battery'),
        throwsA(
          isA<InvalidValueError>().having((e) => e.check, 'check', 'email'),
        ),
      );
      expect(
        () => Credentials.forRegistration(
          'player@example.com',
          'ab',
          'correct horse battery',
        ),
        throwsA(
          isA<InvalidValueError>().having((e) => e.check, 'check', 'username'),
        ),
      );
    });
  });

  group('Account use cases', () {
    late FakeClock clock;
    late InMemorySessionStore sessions;
    late CurrentPlayer player;
    late FakeAccountGateway gateway;
    late RecordingSyncUseCase sync;

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 12, 8, 12));
      sessions = InMemorySessionStore();
      player = CurrentPlayer(sessions, clock);
      gateway = FakeAccountGateway();
      sync = RecordingSyncUseCase();
    });

    test(
      'should_keep_session_and_sync_all_games_when_registering_an_account',
      () async {
        final useCase = RegisterUseCase(gateway, player, sync);
        final credentials = Credentials.forRegistration(
          'player@example.com',
          'hexa_master',
          'correct horse battery staple',
        );

        final view = await useCase.execute(credentials);

        expect(view.isSignedIn, isTrue);
        expect(view.username, 'hexa_master');
        expect(await sessions.hasSession(), isTrue);
        expect(sync.calls, [true]);
      },
    );

    test('should_keep_session_and_sync_all_games_when_signing_in', () async {
      final useCase = SignInUseCase(gateway, player, sync);
      final credentials = Credentials.forSignIn(
        'player@example.com',
        'correct horse battery staple',
      );

      final view = await useCase.execute(credentials);

      expect(view.isSignedIn, isTrue);
      expect(view.username, 'hexa_master');
      expect(await sessions.hasSession(), isTrue);
      expect(sync.calls, [true]);
    });

    test(
      'should_forget_session_and_keep_local_progress_when_signing_out',
      () async {
        final progress = InMemoryProgressRepository();
        final account = ProgressOwner.account('user-1');
        await sessions.keep(
          AuthSession(
            'user-1',
            'alice',
            'tok',
            clock.now.add(const Duration(days: 1)),
          ),
        );
        await progress.save(account, (
          gameId: 'hexa-lines',
          levelId: '',
          best: (stats: const {'score': 4200}, achievedAt: clock.now),
        ));
        final useCase = SignOutUseCase(player);

        await useCase.execute();

        expect(await sessions.hasSession(), isFalse);
        expect(await progress.hasBest(account, 'hexa-lines', ''), isTrue);
      },
    );

    test('should_show_signed_out_when_the_token_expired', () async {
      await sessions.keep(
        AuthSession(
          'user-1',
          'alice',
          'tok',
          clock.now.subtract(const Duration(seconds: 1)),
        ),
      );
      final useCase = GetAccountUseCase(player);

      final view = await useCase.execute();

      expect(view.isSignedIn, isFalse);
      expect(view.username, isEmpty);
      expect(await sessions.hasSession(), isFalse);
    });

    test('should_return_signed_in_account_when_session_is_valid', () async {
      await sessions.keep(
        AuthSession(
          'user-1',
          'alice',
          'tok',
          clock.now.add(const Duration(hours: 2)),
        ),
      );
      final useCase = GetAccountUseCase(player);

      final view = await useCase.execute();

      expect(view.isSignedIn, isTrue);
      expect(view.username, 'alice');
    });
  });

  group('GetLeaderboardUseCase', () {
    late FakeClock clock;
    late InMemorySessionStore sessions;
    late CurrentPlayer player;
    late FakeLeaderboardGateway gateway;

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 12, 8, 12));
      sessions = InMemorySessionStore();
      player = CurrentPlayer(sessions, clock);
      gateway = FakeLeaderboardGateway();
    });

    test('should_mark_the_player_entry_when_signed_in', () async {
      await sessions.keep(
        AuthSession(
          'u-2',
          'valen',
          'tok',
          clock.now.add(const Duration(days: 1)),
        ),
      );
      gateway.entries = [
        LeaderboardEntry(
          1,
          'u-1',
          'andrea',
          9000,
          0,
          0,
          0,
          0,
          DateTime.utc(2026, 12, 1),
          false,
        ),
        LeaderboardEntry(
          2,
          'u-2',
          'valen',
          7500,
          0,
          0,
          0,
          0,
          DateTime.utc(2026, 12, 2),
          false,
        ),
      ];
      final useCase = GetLeaderboardUseCase(gateway, player, 25);

      final page = await useCase.execute('hexa-lines', '', 1);

      expect(gateway.calls.single, (
        gameId: 'hexa-lines',
        levelId: '',
        limit: 25,
        offset: 25,
      ));
      expect(page.map((e) => e.isMine), [false, true]);
    });

    test('should_reject_invalid_page_size_or_negative_page_when_fetching_leaderboard', () {
      expect(
        () => GetLeaderboardUseCase(gateway, player, 0),
        throwsA(isA<InvalidValueError>()),
      );
      expect(
        () => GetLeaderboardUseCase(gateway, player, 101),
        throwsA(isA<InvalidValueError>()),
      );
      final useCase = GetLeaderboardUseCase(gateway, player, 50);
      expect(
        () => useCase.execute('hexa-fit', 'hexa-fit-001', -1),
        throwsA(isA<InvalidValueError>()),
      );
    });

    test('should_reject_invalid_rank_or_non_utc_date_when_building_entry', () {
      expect(
        () => LeaderboardEntry(
          0,
          'u-1',
          'alice',
          100,
          0,
          0,
          0,
          0,
          DateTime.utc(2026, 12, 1),
          false,
        ),
        throwsA(isA<InvalidValueError>()),
      );
      expect(
        () => LeaderboardEntry(
          1,
          'u-1',
          'alice',
          100,
          0,
          0,
          0,
          0,
          DateTime(2026, 12, 1),
          false,
        ),
        throwsA(isA<InvalidValueError>()),
      );
    });
  });
}
