import 'dart:convert';

import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/disk_asset_reader.dart';

/// Integration tests verifying offline-first sync end-to-end with real Drift
/// repositories over `NativeDatabase.memory()`, real variant modules, real HTTP
/// gateways over a scripted [IHttpClient], and [SyncController] (C-24a, C-24c,
/// FR-11..15, ADR-0009).
void main() {
  group('Offline sync integration (Drift in-memory)', () {
    late AppDatabase db;
    late DriftProgressRepository progress;
    late DriftLevelRepository levels;
    late _InMemorySecureStorage secureStorage;
    late SecureSessionStore sessions;
    late CurrentPlayer player;
    late VariantRegistry variants;
    late _FakeClock clock;
    late _FakeConnectivity connectivity;
    late _ScriptedHttpClient httpClient;
    late HttpAccountGateway accountGateway;
    late HttpProgressGateway progressGateway;
    late HttpLevelGateway levelGateway;
    late SyncWithServerUseCase sync;
    late SignInUseCase signIn;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      clock = _FakeClock(DateTime.utc(2026, 12, 8, 12));
      final topology = HexTopology();
      final topologies = TopologyRegistry()..register(topology);
      const levelMapper = LevelMapper();
      final linesCatalog = await AssetLinesCatalog(
        const DiskAssetReader(),
        topology,
      ).load();
      final random = Mulberry32(0);

      variants = VariantRegistry()
        ..register(
          HexaLinesModule(
            linesCatalog,
            random,
            topology,
            4,
            const LinesScoringPolicy(),
            LineClearRule<TileColor>(),
            LinesPresenter(topology, LineClearRule<TileColor>()),
            LinesStateMapper(topology, random, linesCatalog),
          ),
        )
        ..register(
          HexaFitModule(
            FitLevelMapper(topologies, levelMapper),
            clock,
            FitPresenter(topology),
          ),
        )
        ..register(
          HexaSortModule(
            SortLevelMapper(topologies, levelMapper),
            random,
            const SortScoringPolicy(),
            const CascadeTransferRule(),
            const SortPresenter(),
          ),
        )
        ..register(
          HexaMergeModule(
            random,
            topology,
            2,
            const MergeScoringPolicy(),
            SlideMergeRule<NumberTile>(),
            const MergePresenter(),
            MergeStateMapper(topology, random),
          ),
        );

      progress = DriftProgressRepository(
        db,
        const ProgressRowMapper(),
        variants: variants,
      );
      levels = DriftLevelRepository(const DiskAssetReader(), db, levelMapper);
      secureStorage = _InMemorySecureStorage();
      sessions = SecureSessionStore(secureStorage);
      player = CurrentPlayer(sessions, clock);
      connectivity = _FakeConnectivity(online: true);
      httpClient = _ScriptedHttpClient();
      final baseUrl = Uri.parse('https://api.hexablock.example/api/v1');
      accountGateway = HttpAccountGateway(httpClient, baseUrl, clock);
      progressGateway = HttpProgressGateway(httpClient, baseUrl);
      levelGateway = HttpLevelGateway(httpClient, baseUrl, levelMapper);
      final serverSync = ServerSync(
        LevelDownloader(levels, levelGateway, variants),
        GuestProgressMigration(progress, variants),
        GameProgressSync(progress, progressGateway),
        progress,
        variants,
        player,
        connectivity,
        SyncAnnouncer(),
      );
      sync = SyncWithServerUseCase(serverSync);
      signIn = SignInUseCase(accountGateway, player, serverSync);
    });

    tearDown(() async {
      await db.close();
    });

    test('should_merge_guest_progress_into_signed_in_account_and_isolate_other_accounts_when_signing_in', () async {
      final guest = ProgressOwner.guest();
      final alice = ProgressOwner.account(
        '550e8400-e29b-41d4-a716-446655440000',
      );
      final bob = ProgressOwner.account('660e8400-e29b-41d4-a716-446655440001');

      await progress.save(guest, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 4200}, achievedAt: clock.now),
      ));
      await progress.save(bob, (
        gameId: 'hexa-lines',
        levelId: '',
        best: (stats: const {'score': 9800}, achievedAt: clock.now),
      ));

      httpClient.handler = (req) async {
        if (req.uri.path.endsWith('/auth/login')) {
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'user': {
                  'userId': alice.userId,
                  'email': 'alice@example.com',
                  'username': 'alice',
                  'role': 'PLAYER',
                },
                'accessToken': 'jwt-alice',
                'tokenType': 'Bearer',
                'expiresIn': 604800,
              },
              'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
            }),
          );
        }
        if (req.uri.path.endsWith('/levels')) {
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'syncedAt': '2026-12-08T12:00:00.000Z',
                'levels': const <Object>[],
              },
              'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
            }),
          );
        }
        final body = jsonDecode(req.body!) as Map<String, Object?>;
        final gameId = body['gameId']! as String;
        if (gameId == 'hexa-lines') {
          // Server returns a higher high score from another device (5100 > 4200).
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': 'hexa-lines',
                'progressMode': 'ENDLESS',
                'stats': {'score': 5100},
                'achievedAt': '2026-12-07T10:00:00.000Z',
              },
              'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
            }),
          );
        }
        final isEndless = gameId == 'hexa-merge';
        return (
          statusCode: 200,
          headers: const <String, String>{},
          body: jsonEncode({
            'success': true,
            'data': isEndless
                ? {
                    'gameId': gameId,
                    'progressMode': 'ENDLESS',
                    'stats': null,
                    'achievedAt': null,
                  }
                : {
                    'gameId': gameId,
                    'progressMode': 'LEVELS',
                    'levels': const <Object>[],
                  },
            'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
          }),
        );
      };

      final account = await signIn.execute(
        Credentials.forSignIn(
          'alice@example.com',
          'correct horse battery staple',
        ),
      );

      expect(account.isSignedIn, isTrue);
      expect(account.username, 'alice');
      expect(await progress.hasBest(guest, 'hexa-lines', ''), isFalse);
      expect(
        (await progress.bestOf(alice, 'hexa-lines', '')).best.stats['score'],
        5100,
      );
      expect(
        (await progress.bestOf(bob, 'hexa-lines', '')).best.stats['score'],
        9800,
      );
      expect(await progress.pendingGames(alice), isEmpty);
    });

    test('should_validate_downloaded_levels_discard_corrupt_ones_and_expose_valid_new_level_when_syncing', () async {
      final validLevel16 = {
        'formatVersion': 1,
        'gameId': 'hexa-fit',
        'levelId': 'hexa-fit-016',
        'number': 16,
        'version': 1,
        'difficulty': 3,
        'board': {
          'topology': 'hex',
          'shape': {
            'kind': 'cells',
            'cells': [
              [0, 0],
              [1, 0],
              [1, -1],
              [0, -1],
              [-1, 0],
              [-1, 1],
              [0, 1],
            ],
          },
        },
        'payload': {
          'pieces': [
            {
              'cells': [
                [0, 0],
                [1, -1],
                [0, -1],
              ],
            },
            {
              'cells': [
                [0, 0],
                [0, 1],
                [1, 1],
                [2, 0],
              ],
            },
          ],
          'par': {'moves': 5, 'seconds': 30},
        },
      };
      // Ring with a hole in the middle -> rejected by FitLevelBuilder (F1).
      final invalidHoleLevel17 = {
        'formatVersion': 1,
        'gameId': 'hexa-fit',
        'levelId': 'hexa-fit-017',
        'number': 17,
        'version': 1,
        'difficulty': 4,
        'board': {
          'topology': 'hex',
          'shape': {
            'kind': 'cells',
            'cells': [
              [1, 0],
              [1, -1],
              [0, -1],
              [-1, 0],
              [-1, 1],
              [0, 1],
            ],
          },
        },
        'payload': {
          'pieces': [
            {
              'cells': [
                [0, 0],
                [1, 0],
                [1, -1],
                [0, -1],
                [-1, 0],
                [-1, 1],
              ],
            },
          ],
          'par': {'moves': 2, 'seconds': 15},
        },
      };

      httpClient.handler = (req) async => (
        statusCode: 200,
        headers: const <String, String>{},
        body: jsonEncode({
          'success': true,
          'data': {
            'syncedAt': '2026-12-08T14:00:00.000Z',
            'levels': [validLevel16, invalidHoleLevel17],
          },
          'meta': {'timestamp': '2026-12-08T14:00:00.000Z'},
        }),
      );

      final status = await sync.execute();
      final listed = await ListLevelsUseCase(
        LevelCatalogs(levels),
        progress,
        player,
        savedGames: DriftSavedGameRepository(db),
      ).execute('hexa-fit');

      expect(status, SyncStatus.synced);
      expect(listed.any((l) => l.levelId == 'hexa-fit-016'), isTrue);
      expect(listed.any((l) => l.levelId == 'hexa-fit-017'), isFalse);
      expect(await levels.syncCursor(), DateTime.utc(2026, 12, 8, 14));
    });

    test(
      'should_trigger_sync_when_connectivity_returns_and_preserve_data_on_401',
      () async {
        final alice = ProgressOwner.account(
          '550e8400-e29b-41d4-a716-446655440000',
        );
        await sessions.keep(
          AuthSession(
            alice.userId,
            'alice',
            'expired-jwt',
            clock.now.add(const Duration(days: 1)),
          ),
        );
        await progress.save(alice, (
          gameId: 'hexa-merge',
          levelId: '',
          best: (stats: const {'score': 2048}, achievedAt: clock.now),
        ));
        connectivity.setOnline(false);

        httpClient.handler = (req) async {
          if (req.uri.path.endsWith('/levels')) {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'syncedAt': '2026-12-08T15:00:00.000Z',
                  'levels': const <Object>[],
                },
                'meta': {'timestamp': '2026-12-08T15:00:00.000Z'},
              }),
            );
          }
          return (
            statusCode: 401,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': false,
              'error': {
                'code': 'UNAUTHORIZED',
                'message': 'Token expired',
                'details': const <Object>[],
              },
              'meta': {'timestamp': '2026-12-08T15:00:00.000Z'},
            }),
          );
        };

        final statuses = <SyncStatus>[];
        final controller = SyncController(
          connectivity,
          sync,
          onStatusChanged: statuses.add,
        )..start();

        connectivity.setOnline(true);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(controller.lastStatus, SyncStatus.pending);
        expect(statuses, [SyncStatus.pending]);
        expect(await sessions.hasSession(), isFalse);
        expect(
          (await progress.bestOf(alice, 'hexa-merge', '')).best.stats['score'],
          2048,
        );
        expect(await progress.pendingGames(alice), ['hexa-merge']);
      },
    );
  });
}

class _FakeClock implements IClock {
  _FakeClock(this._now);
  final DateTime _now;
  @override
  DateTime get now => _now;
}

class _InMemorySecureStorage implements ISecureStorage {
  final Map<String, String> _values = {};
  @override
  Future<bool> contains(String key) async => _values.containsKey(key);
  @override
  Future<String> read(String key) async =>
      _values[key] ?? (throw StateError('missing key $key'));
  @override
  Future<void> write(String key, String value) async => _values[key] = value;
  @override
  Future<void> delete(String key) async => _values.remove(key);
}

class _FakeConnectivity implements IConnectivity {
  _FakeConnectivity({required this._online});
  bool _online;
  final List<void Function()> _listeners = [];
  void setOnline(bool online) {
    final was = _online;
    _online = online;
    if (!was && online) {
      for (final listener in List.of(_listeners)) {
        listener();
      }
    }
  }

  @override
  Future<bool> isOnline() async => _online;
  @override
  void whenOnline(void Function() action) => _listeners.add(action);
}

class _ScriptedHttpClient implements IHttpClient {
  Future<HttpResponse> Function(HttpRequest request)? handler;
  @override
  Future<HttpResponse> send(HttpRequest request) => handler!(request);
}
