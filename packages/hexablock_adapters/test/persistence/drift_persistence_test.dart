import 'dart:io';

import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/persistence_test_api.dart';

typedef _Api = PersistenceTestApi;

void main() {
  late PersistenceTestApi api;

  setUp(() => api = PersistenceTestApi());
  tearDown(() => api.dispose());

  group('AppDatabase migration', () {
    test('should_keep_the_saved_game_as_the_guests_when_a_version_1_database_is_upgraded', () async {
      // The tables as version 1 created them, with a game in them.
      final old = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(
              'CREATE TABLE saved_games ('
              'game_id TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE last_played ('
              'slot INTEGER NOT NULL PRIMARY KEY CHECK (slot = 1), '
              'game_id TEXT NOT NULL, level_id TEXT NOT NULL)',
            )
            ..execute(
              'INSERT INTO saved_games '
              "VALUES ('hexa-lines', '{\"score\":42}')",
            )
            ..execute('PRAGMA user_version = 1'),
        ),
      );
      addTearDown(old.close);

      final loaded = await DriftSavedGameRepository(old)
          .load(ProgressOwner.guest(), 'hexa-lines');

      expect(loaded, (
        gameId: 'hexa-lines',
        levelId: '',
        payload: '{"score":42}',
      ));
    });

    test('should_keep_every_current_game_as_the_guests_when_a_version_2_database_is_upgraded', () async {
      final old = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(
              'CREATE TABLE saved_games ('
              'game_id TEXT NOT NULL PRIMARY KEY, '
              "level_id TEXT NOT NULL DEFAULT '', payload TEXT NOT NULL)",
            )
            ..execute(
              'CREATE TABLE last_played ('
              'slot INTEGER NOT NULL PRIMARY KEY CHECK (slot = 1), '
              'game_id TEXT NOT NULL, level_id TEXT NOT NULL)',
            )
            ..execute(
              'INSERT INTO saved_games VALUES '
              "('hexa-fit', 'hexa-fit-002', 'fit'), "
              "('hexa-lines', '', 'lines')",
            )
            ..execute(
              "INSERT INTO last_played VALUES (1, 'hexa-fit', 'hexa-fit-002')",
            )
            ..execute('PRAGMA user_version = 2'),
        ),
      );
      addTearDown(old.close);
      final repository = DriftSavedGameRepository(old);
      final guest = ProgressOwner.guest();

      final fit = await repository.load(guest, 'hexa-fit');

      expect(fit, (
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-002',
        payload: 'fit',
      ));
      expect((await repository.load(guest, 'hexa-lines')).payload, 'lines');
      expect(await repository.lastPlayed(guest), (
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-002',
      ));
      expect(
        await repository.hasSaved(
          ProgressOwner.account('user-alice'),
          'hexa-fit',
        ),
        isFalse,
      );
    });

    test(
      'should_leave_the_old_table_whole_when_an_upgrade_stops_halfway',
      () async {
        // Without its last-played table the upgrade fails after it has already
        // changed the saved games.
        late List<Object?> Function() columnsOfTheSavedGames;
        final old = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) {
              raw
                ..execute(
                  'CREATE TABLE saved_games ('
                  'game_id TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL)',
                )
                ..execute("INSERT INTO saved_games VALUES ('hexa-lines', 'x')")
                ..execute('PRAGMA user_version = 1');
              columnsOfTheSavedGames = () => [
                for (final row in raw.select('PRAGMA table_info(saved_games)'))
                  row['name'],
              ];
            },
          ),
        );
        addTearDown(old.close);

        final opening = DriftSavedGameRepository(old)
            .hasSaved(ProgressOwner.guest(), 'hexa-lines');

        await expectLater(opening, throwsA(anything));
        expect(columnsOfTheSavedGames(), ['game_id', 'payload']);
      },
    );
  });

  group('DriftProgressRepository', () {
    test('should_keep_existing_best_when_saving_worse_endless_score', () async {
      await api.givenASyncedBest(
        api.guest,
        _Api.record('hexa-lines', const {'score': 500}),
      );

      await api.keep(
        api.guest,
        _Api.record('hexa-lines', const {'score': 300}, at: _Api.secondHour),
      );

      final stored = await api.progress.bestOf(api.guest, 'hexa-lines', '');
      expect(stored.best.stats['score'], 500);
      expect(stored.best.achievedAt, _Api.firstHour);
      expect(await api.progress.pendingGames(api.guest), isEmpty);
    });

    test('should_keep_existing_best_when_saving_fewer_level_stars', () async {
      await api.givenABest(
        api.guest,
        _Api.record('hexa-fit', const {
          'stars': 3,
          'moves': 6,
          'seconds': 20,
        }, levelId: 'hexa-fit-001'),
      );

      await api.keep(
        api.guest,
        _Api.record(
          'hexa-fit',
          const {'stars': 2, 'moves': 5, 'seconds': 15},
          levelId: 'hexa-fit-001',
          at: _Api.secondHour,
        ),
      );

      final stored = await api.progress.bestOf(
        api.guest,
        'hexa-fit',
        'hexa-fit-001',
      );
      expect(stored.best.stats, {'stars': 3, 'moves': 6, 'seconds': 20});
      expect(stored.best.achievedAt, _Api.firstHour);
    });

    test(
      'should_keep_existing_best_when_saving_more_moves_with_the_same_stars',
      () async {
        await api.givenABest(
          api.guest,
          _Api.record('hexa-fit', const {
            'stars': 3,
            'moves': 6,
            'seconds': 20,
          }, levelId: 'hexa-fit-001'),
        );

        await api.keep(
          api.guest,
          _Api.record(
            'hexa-fit',
            const {'stars': 3, 'moves': 8, 'seconds': 10},
            levelId: 'hexa-fit-001',
            at: _Api.secondHour,
          ),
        );

        final stored = await api.progress.bestOf(
          api.guest,
          'hexa-fit',
          'hexa-fit-001',
        );
        expect(stored.best.stats, {'stars': 3, 'moves': 6, 'seconds': 20});
        expect(stored.best.achievedAt, _Api.firstHour);
      },
    );

    test(
      'should_replace_best_and_mark_pending_when_saving_better_record',
      () async {
        await api.givenASyncedBest(
          api.guest,
          _Api.record('hexa-fit', const {
            'stars': 2,
            'moves': 9,
            'seconds': 35,
          }, levelId: 'hexa-fit-001'),
        );

        await api.keep(
          api.guest,
          _Api.record(
            'hexa-fit',
            const {'stars': 3, 'moves': 7, 'seconds': 25},
            levelId: 'hexa-fit-001',
            at: _Api.secondHour,
          ),
        );

        final stored = await api.progress.bestOf(
          api.guest,
          'hexa-fit',
          'hexa-fit-001',
        );
        expect(stored.best.stats, {'stars': 3, 'moves': 7, 'seconds': 25});
        expect(await api.progress.pendingGames(api.guest), ['hexa-fit']);
      },
    );

    test('should_keep_the_better_record_when_two_are_kept_at_once', () async {
      await Future.wait([
        api.keep(api.guest, _Api.record('hexa-merge', const {'score': 2048})),
        api.keep(api.guest, _Api.record('hexa-merge', const {'score': 128})),
      ]);

      expect(await api.mergeScoreOf(api.guest), 2048);
    });

    test(
      'should_isolate_progress_by_owner_when_guest_and_account_share_database',
      () async {
        await api.givenABest(
          api.guest,
          _Api.record('hexa-merge', const {'score': 128}),
        );

        await api.keep(
          api.alice,
          _Api.record('hexa-merge', const {'score': 2048}),
        );

        expect(await api.mergeScoreOf(api.guest), 128);
        expect(await api.mergeScoreOf(api.alice), 2048);
      },
    );

    test(
      'should_hold_only_the_records_received_when_an_account_replaces_them',
      () async {
        await api.givenTheGuestAndAliceHoldMergeScores();

        await api.progress.replaceAll(api.alice, 'hexa-merge', [
          _Api.record('hexa-merge', const {'score': 4096}),
        ]);

        final records = await api.progress.allOf(api.alice, 'hexa-merge');
        expect(records.single.best.stats['score'], 4096);
        expect(await api.mergeScoreOf(api.guest), 128);
      },
    );

    test(
      'should_discard_only_the_guest_records_when_the_guest_discards_them',
      () async {
        await api.givenTheGuestAndAliceHoldMergeScores();

        await api.progress.discardAll(api.guest, 'hexa-merge');

        expect(
          await api.progress.hasBest(api.guest, 'hexa-merge', ''),
          isFalse,
        );
        expect(await api.progress.hasBest(api.alice, 'hexa-merge', ''), isTrue);
      },
    );
  });

  group('DriftSavedGameRepository', () {
    test(
      'should_hold_no_saved_game_nor_last_played_when_nothing_was_stored',
      () async {
        final repository = api.savedGames;

        final saved = await repository.hasSaved(api.guest, 'hexa-lines');
        final lastPlayed = await repository.hasLastPlayed(api.guest);

        expect(saved, isFalse);
        expect(lastPlayed, isFalse);
      },
    );

    test('should_persist_the_saved_game_when_stored_in_sqlite', () async {
      const game = (gameId: 'hexa-lines', levelId: '', payload: '{"score":42}');

      await api.savedGames.save(api.guest, game);

      expect(await api.savedGames.hasSaved(api.guest, 'hexa-lines'), isTrue);
      expect(await api.savedGames.load(api.guest, 'hexa-lines'), game);
    });

    test('should_keep_level_id_and_separate_saves_per_variant_when_multiple_games_are_saved', () async {
      const fit = (
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-002',
        payload: '{"moves":4}',
      );
      const sort = (
        gameId: 'hexa-sort',
        levelId: 'hexa-sort-003',
        payload: '{"moves":7}',
      );
      await api.savedGames.save(api.guest, fit);

      await api.savedGames.save(api.guest, sort);

      expect(await api.savedGames.load(api.guest, 'hexa-fit'), fit);
      expect(await api.savedGames.load(api.guest, 'hexa-sort'), sort);
    });

    test('should_persist_the_last_played_game_when_stored_in_sqlite', () async {
      const played = (gameId: 'hexa-fit', levelId: 'hexa-fit-003');

      await api.savedGames.rememberLastPlayed(api.guest, played);

      expect(await api.savedGames.hasLastPlayed(api.guest), isTrue);
      expect(await api.savedGames.lastPlayed(api.guest), played);
    });

    test('should_forget_the_saved_game_when_it_is_discarded', () async {
      await api.givenASavedLinesGame();

      await api.savedGames.discard(api.guest, 'hexa-lines');

      expect(await api.savedGames.hasSaved(api.guest, 'hexa-lines'), isFalse);
    });

    test(
      'should_keep_one_saved_game_per_owner_when_they_play_the_same_variant',
      () async {
        const mine = (gameId: 'hexa-lines', levelId: '', payload: 'mine');
        const hers = (gameId: 'hexa-lines', levelId: '', payload: 'hers');
        await api.savedGames.save(api.guest, mine);

        await api.savedGames.save(api.alice, hers);

        expect(await api.savedGames.load(api.guest, 'hexa-lines'), mine);
        expect(await api.savedGames.load(api.alice, 'hexa-lines'), hers);
      },
    );

    test(
      'should_keep_the_other_owners_game_when_one_owner_discards_its_own',
      () async {
        await api.givenASavedLinesGame();

        await api.savedGames.discard(api.alice, 'hexa-lines');

        expect(await api.savedGames.hasSaved(api.guest, 'hexa-lines'), isTrue);
      },
    );

    test('should_keep_one_last_played_game_per_owner_when_both_play', () async {
      const mine = (gameId: 'hexa-lines', levelId: '');
      await api.savedGames.rememberLastPlayed(api.guest, mine);

      await api.savedGames.rememberLastPlayed(api.alice, (
        gameId: 'hexa-merge',
        levelId: '',
      ));

      expect(await api.savedGames.lastPlayed(api.guest), mine);
    });
  });

  group('DriftLevelRepository', () {
    test(
      'should_list_every_bundled_hexa_fit_level_when_the_assets_are_read',
      () async {
        final repository = api.levels;

        final catalog = await repository.bundled('hexa-fit');

        expect(catalog.inOrder.length, 15);
      },
    );

    test(
      'should_list_every_bundled_hexa_sort_level_when_the_assets_are_read',
      () async {
        final repository = api.levels;

        final catalog = await repository.bundled('hexa-sort');

        expect(catalog.inOrder.length, 10);
      },
    );

    test(
      'should_read_the_bundled_document_when_no_download_replaces_it',
      () async {
        final first = await api.firstFitHeader();

        final document = await api.levels.documentOf(first);

        expect(document, contains('"hexa-fit-001"'));
      },
    );

    test(
      'should_load_bundled_and_prefer_downloaded_version_when_stored',
      () async {
        final downloaded = await api.givenANewerFirstFitLevelDownloaded();

        final merged = await api.mergedFitLevels();

        final header = merged.headerOf('hexa-fit-001');
        expect(header.version, (await api.firstFitHeader()).version + 1);
        expect(await api.levels.documentOf(header), downloaded);
      },
    );

    test('should_have_no_sync_cursor_when_levels_were_never_synced', () async {
      final repository = api.levels;

      final cursor = await repository.syncCursor();

      expect(cursor, isNull);
    });

    test('should_keep_the_sync_cursor_when_a_sync_ends', () async {
      final syncedAt = DateTime.utc(2026, 12, 4, 12, 30);

      await api.levels.keepSyncCursor(syncedAt);

      expect(await api.levels.syncCursor(), syncedAt);
    });
  });

  group('SecureSessionStore', () {
    test('should_hold_no_session_when_none_was_kept', () async {
      final store = api.sessions;

      final held = await store.hasSession();

      expect(held, isFalse);
    });

    test(
      'should_restore_the_auth_session_when_it_was_kept_in_secure_storage',
      () async {
        final session = _Api.session;

        await api.sessions.keep(session);

        expect(await api.sessions.hasSession(), isTrue);
        final loaded = await api.sessions.current();
        expect(loaded.userId, 'u-1');
        expect(loaded.username, 'player1');
        expect(loaded.accessToken, 'token-abc');
        expect(loaded.expiresAt, session.expiresAt);
      },
    );

    test('should_forget_the_auth_session_when_it_is_cleared', () async {
      await api.givenAKeptSession();

      await api.sessions.clear();

      expect(await api.sessions.hasSession(), isFalse);
    });
  });

  group('AppDatabase', () {
    test(
      'should_keep_the_best_result_when_the_database_file_is_opened_again',
      () async {
        final folder = await Directory.systemTemp.createTemp('hexablock');
        addTearDown(() => folder.delete(recursive: true));
        final path = '${folder.path}/hexablock.sqlite';
        final owner = ProgressOwner.guest();
        final first = AppDatabase(NativeDatabase(File(path)));
        await DriftProgressRepository(
          first,
          const ProgressRowMapper(),
        ).saveWhen(owner, (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 2, 'moves': 7, 'seconds': 30},
            achievedAt: DateTime.utc(2026, 12, 4, 10),
          ),
        ), (_) => true);
        await first.close();
        final again = AppDatabase(NativeDatabase(File(path)));
        addTearDown(again.close);

        final stored = await DriftProgressRepository(
          again,
          const ProgressRowMapper(),
        ).bestOf(owner, 'hexa-fit', 'hexa-fit-001');

        expect(stored.best.stats['stars'], 2);
      },
    );
  });
}
