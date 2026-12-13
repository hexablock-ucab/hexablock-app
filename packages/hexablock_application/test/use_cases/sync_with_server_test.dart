import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/sync_and_account_test_api.dart';

void main() {
  group('SyncWithServerUseCase', () {
    late SyncTestApi api;

    setUp(() {
      api = SyncTestApi();
    });

    test(
      'should_return_offline_and_touch_nothing_when_device_has_no_connection',
      () async {
        api.connectivity.setOnline(false);

        final status = await api.useCase.execute();

        expect(status, SyncStatus.offline);
        expect(api.levelGateway.cursors, isEmpty);
        expect(api.progressGateway.calls, isEmpty);
      },
    );

    test('should_store_valid_levels_and_discard_invalid_ones_when_syncing_as_guest', () async {
      final syncedAt = DateTime.utc(2026, 12, 8, 13, 0);
      final validHeader = LevelHeader(
        id: 'hexa-fit-016',
        gameId: 'hexa-fit',
        number: 16,
        version: 1,
        difficulty: 3,
      );
      final invalidHeader = LevelHeader(
        id: 'hexa-fit-017',
        gameId: 'hexa-fit',
        number: 17,
        version: 1,
        difficulty: 3,
      );
      api.levelGateway.nextPage = (
        levels: [
          (header: validHeader, document: '{"valid":true}'),
          (header: invalidHeader, document: 'INVALID'),
        ],
        syncedAt: syncedAt,
      );

      final status = await api.useCase.execute();

      expect(status, SyncStatus.synced);
      final downloaded = await api.levels.downloaded('hexa-fit');
      expect(downloaded.contains('hexa-fit-016'), isTrue);
      expect(downloaded.contains('hexa-fit-017'), isFalse);
      expect(await api.levels.syncCursor(), syncedAt);
      expect(api.progressGateway.calls, isEmpty);
    });

    test('should_merge_guest_progress_into_account_without_touching_other_accounts_when_syncing', () async {
      final guest = ProgressOwner.guest();
      final alice = ProgressOwner.account('user-alice');
      final bob = ProgressOwner.account('user-bob');
      final t1 = DateTime.utc(2026, 12, 7, 10);
      final t2 = DateTime.utc(2026, 12, 8, 10);
      await api.progress.save(guest, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 4500}, achievedAt: t2),
      ));
      await api.progress.save(bob, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 9900}, achievedAt: t1),
      ));
      await api.givenSignedIn(userId: 'user-alice', username: 'alice');

      final status = await api.useCase.execute();

      expect(status, SyncStatus.synced);
      expect(await api.progress.hasBest(guest, 'hexa-lines', ''), isFalse);
      expect(
        (await api.progress.bestOf(
          alice,
          'hexa-lines',
          '',
        )).best.stats['score'],
        4500,
      );
      expect(
        (await api.progress.bestOf(bob, 'hexa-lines', '')).best.stats['score'],
        9900,
      );
      expect(api.progressGateway.calls.single.gameId, 'hexa-lines');
      expect(await api.progress.pendingGames(alice), isEmpty);
    });

    test('should_keep_the_local_result_and_pending_mark_when_it_beats_the_merged_answer', () async {
      final alice = ProgressOwner.account('user-1');
      final t1 = DateTime.utc(2026, 12, 7, 10);
      final t2 = DateTime.utc(2026, 12, 8, 10);
      await api.givenSignedIn();
      await api.progress.save(alice, (
        gameId: 'hexa-merge',
        levelId: '',
        best: (stats: const {'score': 2048}, achievedAt: t1),
      ));
      api.progressGateway.handler = (gameId, local, session) async {
        // Simulate player beating their score while the HTTP call is in flight.
        await api.progress.save(alice, (
          gameId: 'hexa-merge',
          levelId: '',
          best: (stats: const {'score': 4096}, achievedAt: t2),
        ));
        return (
          authorized: true,
          merged: [
            (
              gameId: 'hexa-merge',
              levelId: '',
              best: (stats: const {'score': 2048}, achievedAt: t1),
            ),
          ],
        );
      };

      final status = await api.useCase.execute();

      expect(status, SyncStatus.pending);
      expect(
        (await api.progress.bestOf(
          alice,
          'hexa-merge',
          '',
        )).best.stats['score'],
        4096,
      );
      expect(await api.progress.pendingGames(alice), ['hexa-merge']);
    });

    test('should_forget_session_and_preserve_local_progress_when_server_returns_unauthorized', () async {
      final alice = ProgressOwner.account('user-1');
      await api.givenSignedIn();
      await api.progress.save(alice, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 3000}, achievedAt: api.clock.now),
      ));
      api.progressGateway.handler = (_, _, _) async =>
          (authorized: false, merged: const <ProgressRecord>[]);

      final status = await api.useCase.execute();

      expect(status, SyncStatus.pending);
      expect(await api.sessions.hasSession(), isFalse);
      expect(await api.progress.hasBest(alice, 'hexa-lines', ''), isTrue);
      expect(await api.progress.pendingGames(alice), ['hexa-lines']);
    });

    test('should_omit_rejected_level_on_retry_and_keep_local_record_when_server_rejects_one_item', () async {
      final alice = ProgressOwner.account('user-1');
      await api.givenSignedIn();
      await api.progress.save(alice, (
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-001',
        best: (
          stats: const {'stars': 3, 'moves': 5, 'seconds': 20},
          achievedAt: api.clock.now,
        ),
      ));
      await api.progress.save(alice, (
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-999',
        best: (
          stats: const {'stars': 2, 'moves': 8, 'seconds': 40},
          achievedAt: api.clock.now,
        ),
      ));
      var attempt = 0;
      api.progressGateway.handler = (gameId, local, session) async {
        attempt++;
        if (attempt == 1) {
          final badIndex = local.indexWhere((r) => r.levelId == 'hexa-fit-999');
          throw RemoteError(
            RemoteErrorKind.notFound,
            'LEVEL_NOT_FOUND',
            'Unknown level',
            [(field: 'levels[$badIndex].levelId', issue: 'Unknown levelId')],
          );
        }
        return (authorized: true, merged: local);
      };

      final status = await api.useCase.execute();

      expect(status, SyncStatus.synced);
      expect(attempt, 2);
      expect(api.progressGateway.calls.last.local.map((r) => r.levelId), [
        'hexa-fit-001',
      ]);
      expect(
        await api.progress.hasBest(alice, 'hexa-fit', 'hexa-fit-001'),
        isTrue,
      );
      expect(
        await api.progress.hasBest(alice, 'hexa-fit', 'hexa-fit-999'),
        isTrue,
      );
    });

    test('should_sync_the_known_levels_when_the_server_rejects_one_unknown_level_at_a_time', () async {
      final alice = ProgressOwner.account('user-1');
      await api.givenSignedIn();
      for (final levelId in ['hexa-fit-001', 'hexa-fit-998', 'hexa-fit-999']) {
        await api.progress.save(alice, (
          gameId: 'hexa-fit',
          levelId: levelId,
          best: (
            stats: const {'stars': 3, 'moves': 5, 'seconds': 20},
            achievedAt: api.clock.now,
          ),
        ));
      }
      // The API names only the first unknown level it finds.
      api.progressGateway.handler = (gameId, local, session) async {
        final bad = local.indexWhere((r) => r.levelId != 'hexa-fit-001');
        if (bad >= 0) {
          throw RemoteError(
            RemoteErrorKind.notFound,
            'LEVEL_NOT_FOUND',
            'Unknown level',
            [(field: 'levels[$bad].levelId', issue: 'Unknown levelId')],
          );
        }
        return (authorized: true, merged: local);
      };

      final status = await api.useCase.execute();

      expect(status, SyncStatus.synced);
      expect(api.progressGateway.calls.last.local.map((r) => r.levelId), [
        'hexa-fit-001',
      ]);
      expect(
        await api.progress.hasBest(alice, 'hexa-fit', 'hexa-fit-999'),
        isTrue,
      );
    });

    test(
      'should_sync_every_registered_variant_when_include_all_games_is_true',
      () async {
        await api.givenSignedIn();

        final status = await api.useCase.execute(includeAllGames: true);

        expect(status, SyncStatus.synced);
        expect(api.progressGateway.calls.map((c) => c.gameId), [
          'hexa-lines',
          'hexa-fit',
          'hexa-sort',
          'hexa-merge',
        ]);
      },
    );

    test('should_return_offline_and_keep_pending_when_gateway_throws_offline_error', () async {
      final alice = ProgressOwner.account('user-1');
      await api.givenSignedIn();
      await api.progress.save(alice, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 1200}, achievedAt: api.clock.now),
      ));
      api.levelGateway.nextError = RemoteError(
        RemoteErrorKind.offline,
        'OFFLINE',
        'No connection',
      );
      api.progressGateway.handler = (_, _, _) async =>
          throw RemoteError(RemoteErrorKind.timeout, 'TIMEOUT', 'Timed out');

      final status = await api.useCase.execute();

      expect(status, SyncStatus.offline);
      expect(await api.progress.pendingGames(alice), ['hexa-lines']);
    });
  });

  test('should_tell_the_listener_when_a_sync_ends', () async {
    final api = SyncTestApi();

    await api.useCase.execute();

    expect(api.listener.ended, 1);
  });
}
