import 'dart:io';

import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

void main() {
  group('DriftProgressRepository', () {
    late AppDatabase database;
    late DriftProgressRepository repository;

    setUp(() {
      database = AppDatabase(NativeDatabase.memory());
      repository = DriftProgressRepository(database, const ProgressRowMapper());
    });

    tearDown(() async {
      await database.close();
    });

    test('should_keep_existing_best_when_saving_worse_endless_score', () async {
      final owner = ProgressOwner.guest();
      final t1 = DateTime.utc(2026, 12, 4, 10, 0);
      final t2 = DateTime.utc(2026, 12, 4, 11, 0);

      await repository.save(owner, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 500}, achievedAt: t1),
      ));
      await repository.clearPending(owner, 'hexa-lines');
      await repository.save(owner, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 300}, achievedAt: t2),
      ));

      final stored = await repository.bestOf(owner, 'hexa-lines', '');
      expect(stored.best.stats['score'], 500);
      expect(stored.best.achievedAt, t1);
      expect(await repository.pendingGames(owner), isEmpty);
    });

    test(
      'should_keep_existing_best_when_saving_worse_level_stars_or_moves',
      () async {
        final owner = ProgressOwner.guest();
        final t1 = DateTime.utc(2026, 12, 4, 10, 0);
        final t2 = DateTime.utc(2026, 12, 4, 11, 0);
        final t3 = DateTime.utc(2026, 12, 4, 12, 0);

        await repository.save(owner, (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 3, 'moves': 6, 'seconds': 20},
            achievedAt: t1,
          ),
        ));
        await repository.save(owner, (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 2, 'moves': 5, 'seconds': 15},
            achievedAt: t2,
          ),
        ));
        await repository.save(owner, (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 3, 'moves': 8, 'seconds': 10},
            achievedAt: t3,
          ),
        ));

        final stored = await repository.bestOf(
          owner,
          'hexa-fit',
          'hexa-fit-001',
        );
        expect(stored.best.stats, {'stars': 3, 'moves': 6, 'seconds': 20});
        expect(stored.best.achievedAt, t1);
      },
    );

    test(
      'should_replace_best_and_mark_pending_when_saving_better_record',
      () async {
        final owner = ProgressOwner.guest();
        final t1 = DateTime.utc(2026, 12, 4, 10, 0);
        final t2 = DateTime.utc(2026, 12, 4, 11, 0);

        await repository.save(owner, (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 2, 'moves': 9, 'seconds': 35},
            achievedAt: t1,
          ),
        ));
        await repository.clearPending(owner, 'hexa-fit');
        await repository.save(owner, (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 3, 'moves': 7, 'seconds': 25},
            achievedAt: t2,
          ),
        ));

        final stored = await repository.bestOf(
          owner,
          'hexa-fit',
          'hexa-fit-001',
        );
        expect(stored.best.stats, {'stars': 3, 'moves': 7, 'seconds': 25});
        expect(await repository.pendingGames(owner), ['hexa-fit']);
      },
    );

    test(
      'should_isolate_progress_by_owner_when_guest_and_account_share_database',
      () async {
        final guest = ProgressOwner.guest();
        final alice = ProgressOwner.account('user-alice');
        final now = DateTime.utc(2026, 12, 4, 10, 0);

        await repository.save(guest, (
          gameId: 'hexa-merge',
          levelId: '',
          best: (stats: const {'score': 128}, achievedAt: now),
        ));
        await repository.save(alice, (
          gameId: 'hexa-merge',
          levelId: '',
          best: (stats: const {'score': 2048}, achievedAt: now),
        ));

        expect(
          (await repository.bestOf(
            guest,
            'hexa-merge',
            '',
          )).best.stats['score'],
          128,
        );
        expect(
          (await repository.bestOf(
            alice,
            'hexa-merge',
            '',
          )).best.stats['score'],
          2048,
        );

        await repository.replaceAll(alice, 'hexa-merge', [
          (
            gameId: 'hexa-merge',
            levelId: '',
            best: (stats: const {'score': 4096}, achievedAt: now),
          ),
        ]);
        expect(
          (await repository.allOf(
            alice,
            'hexa-merge',
          )).single.best.stats['score'],
          4096,
        );

        await repository.discardAll(guest, 'hexa-merge');
        expect(await repository.hasBest(guest, 'hexa-merge', ''), isFalse);
        expect(await repository.hasBest(alice, 'hexa-merge', ''), isTrue);
      },
    );
  });

  group('AppDatabase', () {
    test(
      'should_keep_the_best_result_when_the_database_file_is_opened_again',
      () async {
        final folder = await Directory.systemTemp.createTemp('hexablock');
        addTearDown(() => folder.delete(recursive: true));
        final path = '${folder.path}/hexablock.sqlite';
        final owner = ProgressOwner.guest();
        final first = AppDatabase.file(path);
        await DriftProgressRepository(first, const ProgressRowMapper()).save(
          owner,
          (
            gameId: 'hexa-fit',
            levelId: 'hexa-fit-001',
            best: (
              stats: const {'stars': 2, 'moves': 7, 'seconds': 30},
              achievedAt: DateTime.utc(2026, 12, 4, 10),
            ),
          ),
        );
        await first.close();
        final again = AppDatabase.file(path);
        addTearDown(again.close);

        final stored = await DriftProgressRepository(
          again,
          const ProgressRowMapper(),
        ).bestOf(owner, 'hexa-fit', 'hexa-fit-001');

        expect(stored.best.stats['stars'], 2);
      },
    );
  });

  group('DriftSavedGameRepository', () {
    late AppDatabase database;
    late DriftSavedGameRepository repository;

    setUp(() {
      database = AppDatabase(NativeDatabase.memory());
      repository = DriftSavedGameRepository(database);
    });

    tearDown(() async {
      await database.close();
    });

    test(
      'should_persist_saved_game_and_last_played_when_stored_in_sqlite',
      () async {
        expect(await repository.hasSaved('hexa-lines'), isFalse);
        expect(await repository.hasLastPlayed(), isFalse);

        await repository.save((
          gameId: 'hexa-lines',
          levelId: '',
          payload: '{"score":42}',
        ));
        await repository.rememberLastPlayed((
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-003',
        ));

        expect(await repository.hasSaved('hexa-lines'), isTrue);
        expect(await repository.load('hexa-lines'), (
          gameId: 'hexa-lines',
          levelId: '',
          payload: '{"score":42}',
        ));
        expect(await repository.hasLastPlayed(), isTrue);
        expect(await repository.lastPlayed(), (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-003',
        ));

        await repository.discard('hexa-lines');
        expect(await repository.hasSaved('hexa-lines'), isFalse);
      },
    );

    test('should_keep_saved_games_isolated_per_variant_and_keep_last_level_when_stored_in_sqlite', () async {
      await repository.save((
        gameId: 'hexa-lines',
        levelId: '',
        payload: 'lines-payload',
      ));
      await repository.save((
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-001',
        payload: 'fit-level-1',
      ));
      await repository.save((
        gameId: 'hexa-sort',
        levelId: 'hexa-sort-002',
        payload: 'sort-level-2',
      ));
      await repository.save((
        gameId: 'hexa-merge',
        levelId: '',
        payload: 'merge-payload',
      ));
      await repository.save((
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-003',
        payload: 'fit-level-3',
      ));

      expect(await repository.load('hexa-lines'), (
        gameId: 'hexa-lines',
        levelId: '',
        payload: 'lines-payload',
      ));
      expect(await repository.load('hexa-fit'), (
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-003',
        payload: 'fit-level-3',
      ));
      expect(await repository.load('hexa-sort'), (
        gameId: 'hexa-sort',
        levelId: 'hexa-sort-002',
        payload: 'sort-level-2',
      ));
      expect(await repository.load('hexa-merge'), (
        gameId: 'hexa-merge',
        levelId: '',
        payload: 'merge-payload',
      ));

      await repository.discard('hexa-sort');
      expect(await repository.hasSaved('hexa-sort'), isFalse);
      expect(await repository.hasSaved('hexa-fit'), isTrue);
      expect(await repository.hasSaved('hexa-lines'), isTrue);
      expect(await repository.hasSaved('hexa-merge'), isTrue);
    });
  });

  group('DriftLevelRepository', () {
    late AppDatabase database;
    late DriftLevelRepository repository;

    setUp(() {
      database = AppDatabase(NativeDatabase.memory());
      repository = DriftLevelRepository(
        const _DiskAssetReader('../../app'),
        database,
        const LevelMapper(),
      );
    });

    tearDown(() async {
      await database.close();
    });

    test(
      'should_load_bundled_and_prefer_downloaded_version_when_stored',
      () async {
        final fitBundled = await repository.bundled('hexa-fit');
        final sortBundled = await repository.bundled('hexa-sort');
        expect(fitBundled.inOrder.length, 15);
        expect(sortBundled.inOrder.length, 10);

        final first = fitBundled.headerOf('hexa-fit-001');
        final bundledDoc = await repository.documentOf(first);
        expect(bundledDoc, contains('"hexa-fit-001"'));

        final updatedHeader = LevelHeader(
          id: first.id,
          gameId: first.gameId,
          number: first.number,
          version: first.version + 1,
          difficulty: first.difficulty,
        );
        final updatedDoc = bundledDoc.replaceFirst(
          '"version": ${first.version}',
          '"version": ${updatedHeader.version}',
        );
        await repository.store([(header: updatedHeader, document: updatedDoc)]);

        final downloaded = await repository.downloaded('hexa-fit');
        final merged = fitBundled.mergedWith(downloaded);
        expect(merged.headerOf('hexa-fit-001').version, updatedHeader.version);
        expect(
          await repository.documentOf(merged.headerOf('hexa-fit-001')),
          updatedDoc,
        );

        expect(await repository.syncCursor(), isNull);
        final syncedAt = DateTime.utc(2026, 12, 4, 12, 30);
        await repository.keepSyncCursor(syncedAt);
        expect(await repository.syncCursor(), syncedAt);
      },
    );
  });

  group('SecureSessionStore', () {
    test(
      'should_persist_restore_and_clear_auth_session_when_using_secure_storage',
      () async {
        final storage = _InMemorySecureStorage();
        final store = SecureSessionStore(storage);
        final session = AuthSession(
          'u-1',
          'player1',
          'token-abc',
          DateTime.utc(2026, 12, 5, 0, 0),
        );

        expect(await store.hasSession(), isFalse);
        await store.keep(session);

        expect(await store.hasSession(), isTrue);
        final loaded = await store.current();
        expect(loaded.userId, 'u-1');
        expect(loaded.username, 'player1');
        expect(loaded.accessToken, 'token-abc');
        expect(loaded.expiresAt, session.expiresAt);

        await store.clear();
        expect(await store.hasSession(), isFalse);
      },
    );
  });
}

class _DiskAssetReader implements IAssetReader {
  const _DiskAssetReader(this._root);

  final String _root;

  @override
  Future<String> readText(String path) => File('$_root/$path').readAsString();
}

class _InMemorySecureStorage implements ISecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<bool> contains(String key) async => _values.containsKey(key);

  @override
  Future<String> read(String key) async =>
      _values[key] ?? (throw StateError('missing key $key'));

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
