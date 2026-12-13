import 'dart:convert';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

class _FakeClock implements IClock {
  _FakeClock(this._now);
  final DateTime _now;
  @override
  DateTime get now => _now;
}

class _FakeHttpClient implements IHttpClient {
  final List<HttpRequest> requests = [];
  Future<HttpResponse> Function(HttpRequest request)? handler;

  @override
  Future<HttpResponse> send(HttpRequest request) async {
    requests.add(request);
    final fn = handler;
    if (fn == null) {
      throw StateError('No handler configured for ${request.uri}');
    }
    return fn(request);
  }
}

void main() {
  final baseUrl = Uri.parse('https://api.hexablock.example/api/v1');
  final clock = _FakeClock(DateTime.utc(2026, 12, 8, 12));

  group('HttpAccountGateway', () {
    late _FakeHttpClient client;
    late HttpAccountGateway gateway;

    setUp(() {
      client = _FakeHttpClient();
      gateway = HttpAccountGateway(client, baseUrl, clock);
    });

    test(
      'should_register_and_return_session_when_api_responds_with_201',
      () async {
        client.handler = (req) async => (
          statusCode: 201,
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({
            'success': true,
            'data': {
              'user': {
                'userId': '550e8400-e29b-41d4-a716-446655440000',
                'email': 'player@example.com',
                'username': 'hexa_master',
                'role': 'PLAYER',
              },
              'accessToken': 'jwt-token-123',
              'tokenType': 'Bearer',
              'expiresIn': 604800,
            },
            'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
          }),
        );

        final session = await gateway.register(
          Credentials.forRegistration(
            'player@example.com',
            'hexa_master',
            'correct horse battery staple',
          ),
        );

        expect(client.requests.single.method, 'POST');
        expect(
          client.requests.single.uri.toString(),
          'https://api.hexablock.example/api/v1/auth/register',
        );
        expect(session.userId, '550e8400-e29b-41d4-a716-446655440000');
        expect(session.username, 'hexa_master');
        expect(session.accessToken, 'jwt-token-123');
        expect(
          session.expiresAt,
          clock.now.add(const Duration(seconds: 604800)),
        );
      },
    );

    test(
      'should_map_conflict_unauthorized_and_server_errors_when_auth_fails',
      () async {
        client.handler = (_) async => (
          statusCode: 409,
          headers: const <String, String>{},
          body: jsonEncode({
            'success': false,
            'error': {
              'code': 'EMAIL_TAKEN',
              'message': 'An account with this email already exists',
              'details': [
                {'field': 'email', 'issue': 'Email is already registered'},
              ],
            },
            'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
          }),
        );

        await expectLater(
          gateway.register(
            Credentials.forRegistration(
              'player@example.com',
              'hexa_master',
              'correct horse battery staple',
            ),
          ),
          throwsA(
            isA<RemoteError>()
                .having((e) => e.kind, 'kind', RemoteErrorKind.emailTaken)
                .having((e) => e.code, 'code', 'EMAIL_TAKEN'),
          ),
        );

        client.handler = (_) async => (
          statusCode: 401,
          headers: const <String, String>{},
          body: jsonEncode({
            'success': false,
            'error': {
              'code': 'INVALID_CREDENTIALS',
              'message': 'Invalid email or password',
              'details': const <Object>[],
            },
            'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
          }),
        );

        await expectLater(
          gateway.signIn(
            Credentials.forSignIn(
              'player@example.com',
              'correct horse battery staple',
            ),
          ),
          throwsA(
            isA<RemoteError>().having(
              (e) => e.kind,
              'kind',
              RemoteErrorKind.invalidCredentials,
            ),
          ),
        );

        client.handler = (_) async => throw const HttpTransportException(
          HttpTransportFailure.offline,
          'Socket closed',
        );

        await expectLater(
          gateway.signIn(
            Credentials.forSignIn(
              'player@example.com',
              'correct horse battery staple',
            ),
          ),
          throwsA(
            isA<RemoteError>().having(
              (e) => e.kind,
              'kind',
              RemoteErrorKind.offline,
            ),
          ),
        );
      },
    );
  });

  group('HttpProgressGateway', () {
    late _FakeHttpClient client;
    late HttpProgressGateway gateway;
    final session = AuthSession(
      '550e8400-e29b-41d4-a716-446655440000',
      'hexa_master',
      'jwt-secret',
      DateTime.utc(2026, 12, 15),
    );

    setUp(() {
      client = _FakeHttpClient();
      gateway = HttpProgressGateway(client, baseUrl);
    });

    test(
      'should_sync_endless_and_level_progress_using_p1_stats_when_authorized',
      () async {
        client.handler = (req) async {
          final body = jsonDecode(req.body!) as Map<String, Object?>;
          if (body['gameId'] == 'hexa-lines') {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'gameId': 'hexa-lines',
                  'progressMode': 'ENDLESS',
                  'stats': {'score': 5100},
                  'achievedAt': '2026-11-27T11:15:00.000Z',
                },
                'meta': {'timestamp': '2026-11-28T18:00:00.000Z'},
              }),
            );
          }
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': 'hexa-fit',
                'progressMode': 'LEVELS',
                'levels': [
                  {
                    'levelId': 'hexa-fit-001',
                    'stats': {'stars': 3, 'moves': 4, 'seconds': 22},
                    'achievedAt': '2026-11-28T16:10:00.000Z',
                  },
                ],
              },
              'meta': {'timestamp': '2026-11-28T18:00:00.000Z'},
            }),
          );
        };

        final endless = await gateway.sync('hexa-lines', [
          (
            gameId: 'hexa-lines',
            levelId: '',
            best: (
              stats: const {'score': 4250},
              achievedAt: DateTime.utc(2026, 11, 28, 17, 40),
            ),
          ),
        ], session);

        final fit = await gateway.sync('hexa-fit', [
          (
            gameId: 'hexa-fit',
            levelId: 'hexa-fit-001',
            best: (
              stats: const {'stars': 3, 'moves': 4, 'seconds': 22},
              achievedAt: DateTime.utc(2026, 11, 28, 16, 10),
            ),
          ),
        ], session);

        expect(endless.authorized, isTrue);
        expect(endless.merged.single.best.stats, {'score': 5100});
        expect(fit.authorized, isTrue);
        expect(fit.merged.single.levelId, 'hexa-fit-001');
        expect(fit.merged.single.best.stats, {
          'stars': 3,
          'moves': 4,
          'seconds': 22,
        });
        expect(
          client.requests.first.headers['Authorization'],
          'Bearer jwt-secret',
        );
      },
    );

    test(
      'should_return_unauthorized_sync_answer_when_server_returns_401',
      () async {
        client.handler = (_) async => (
          statusCode: 401,
          headers: const <String, String>{},
          body: jsonEncode({
            'success': false,
            'error': {
              'code': 'UNAUTHORIZED',
              'message': 'Authentication required',
              'details': const <Object>[],
            },
            'meta': {'timestamp': '2026-11-28T18:00:00.000Z'},
          }),
        );

        final answer = await gateway.sync('hexa-lines', const [], session);

        expect(answer.authorized, isFalse);
        expect(answer.merged, isEmpty);
      },
    );

    test('should_name_the_refused_levels_when_the_api_points_at_entries', () {
      client.handler = (req) async => (
        statusCode: 404,
        headers: const <String, String>{},
        body: jsonEncode({
          'success': false,
          'error': {
            'code': 'LEVEL_NOT_FOUND',
            'message': 'Unknown level',
            'details': [
              {'field': 'levels[1].levelId', 'issue': 'Unknown levelId'},
            ],
          },
          'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
        }),
      );

      expect(
        gateway.sync('hexa-fit', [
          for (final id in ['hexa-fit-001', 'hexa-fit-999'])
            (
              gameId: 'hexa-fit',
              levelId: id,
              best: (
                stats: const {'stars': 3},
                achievedAt: DateTime.utc(2026, 12, 8),
              ),
            ),
        ], AuthSession('user-1', 'ana', 'token', DateTime.utc(2027))),
        throwsA(
          isA<ProgressRejected>().having((e) => e.levelIds, 'levelIds', {
            'hexa-fit-999',
          }),
        ),
      );
    });
  });

  group('HttpLeaderboardGateway and HttpLevelGateway', () {
    late _FakeHttpClient client;

    setUp(() {
      client = _FakeHttpClient();
    });

    test(
      'should_parse_global_and_level_leaderboard_entries_when_api_responds_200',
      () async {
        final gateway = HttpLeaderboardGateway(client, baseUrl);
        client.handler = (req) async {
          if (req.uri.path.contains('/levels/')) {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'gameId': 'hexa-fit',
                  'levelId': 'hexa-fit-001',
                  'entries': [
                    {
                      'rank': 1,
                      'userId': '660e8400-e29b-41d4-a716-446655440001',
                      'username': 'puzzle_pro',
                      'stats': {'stars': 3, 'moves': 4, 'seconds': 18},
                      'achievedAt': '2026-11-28T10:00:00.000Z',
                    },
                  ],
                },
                'meta': {
                  'timestamp': '2026-11-28T18:00:00.000Z',
                  'pagination': {'limit': 50, 'offset': 0, 'total': 1},
                },
              }),
            );
          }
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': 'hexa-fit',
                'progressMode': 'LEVELS',
                'entries': [
                  {
                    'rank': 1,
                    'userId': '550e8400-e29b-41d4-a716-446655440000',
                    'username': 'hexa_master',
                    'levelsCompleted': 15,
                    'stats': {'stars': 45, 'moves': 150, 'seconds': 412},
                    'achievedAt': '2026-11-28T16:10:00.000Z',
                  },
                ],
              },
              'meta': {
                'timestamp': '2026-11-28T18:00:00.000Z',
                'pagination': {'limit': 50, 'offset': 0, 'total': 1},
              },
            }),
          );
        };

        final global = await gateway.fetch('hexa-fit', '', 50, 0);
        final perLevel = await gateway.fetch('hexa-fit', 'hexa-fit-001', 50, 0);

        expect(global.single.levelsCompleted, 15);
        expect(global.single.stars, 45);
        expect(global.single.seconds, 412);
        expect(perLevel.single.username, 'puzzle_pro');
        expect(perLevel.single.moves, 4);
        expect(perLevel.single.seconds, 18);
      },
    );

    test('should_isolate_malformed_level_items_and_keep_valid_ones_when_fetching_levels', () async {
      final gateway = HttpLevelGateway(client, baseUrl, const LevelMapper());
      client.handler = (_) async => (
        statusCode: 200,
        headers: const <String, String>{},
        body: jsonEncode({
          'success': true,
          'data': {
            'syncedAt': '2026-12-08T18:00:00.000Z',
            'levels': [
              {
                'formatVersion': 1,
                'gameId': 'hexa-sort',
                'levelId': 'hexa-sort-001',
                'number': 1,
                'version': 2,
                'difficulty': 1,
                'board': {
                  'topology': 'hex',
                  'shape': {'kind': 'regular', 'radius': 2},
                },
                'payload': {
                  'goal': 1,
                  'tray': {
                    'seed': 1001,
                    'colors': ['red', 'cyan', 'green'],
                    'stackSize': {'min': 1, 'max': 4},
                  },
                  'moveThresholds': [15, 10],
                },
              },
              {'broken': true},
            ],
          },
          'meta': {'timestamp': '2026-12-08T18:00:00.000Z'},
        }),
      );

      final cursor = DateTime.utc(2026, 12, 1);
      final page = await gateway.fetchSince(cursor);

      expect(
        client.requests.single.uri.queryParameters['updatedAfter'],
        '2026-12-01T00:00:00.000Z',
      );
      expect(page.syncedAt, DateTime.utc(2026, 12, 8, 18));
      expect(page.levels.length, 1);
      expect(page.levels.single.header.id, 'hexa-sort-001');
      expect(page.levels.single.header.version, 2);
    });

    test(
      'should_adapt_package_http_client_requests_and_errors_when_sending',
      () async {
        final mock = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.body, '{"ping":true}');
          return http.Response('{"ok":true}', 200);
        });
        final adapter = PackageHttpClient(mock);

        final response = await adapter.send((
          method: 'POST',
          uri: Uri.parse('https://example.test/ping'),
          headers: const {'Content-Type': 'application/json'},
          body: '{"ping":true}',
          timeout: const Duration(seconds: 5),
        ));

        expect(response.statusCode, 200);
        expect(response.body, '{"ok":true}');
        adapter.close();
      },
    );

    test('should_report_too_many_attempts_when_server_returns_429', () async {
      for (final body in [
        '{"success":false,"error":{"code":"TOO_MANY_REQUESTS",'
            '"message":"Too many requests","details":[]}}',
        '',
      ]) {
        final error = parseErrorResponse((
          statusCode: 429,
          headers: const <String, String>{},
          body: body,
        ));

        expect(error.kind, RemoteErrorKind.tooManyRequests);
        expect(error.code, 'TOO_MANY_REQUESTS');
      }
    });
  });
}
