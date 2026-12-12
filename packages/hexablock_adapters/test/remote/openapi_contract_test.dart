import 'dart:convert';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

/// Client-side contract tests verifying that every outbound request and inbound
/// response of the Layer-3 HTTP gateways conforms strictly to
/// `hexablock-api/docs/openapi.yaml` (`origin/main`, decision P-1; C-26, FR-25).
void main() {
  final baseUrl = Uri.parse('https://api.hexablock.example/api/v1');
  final clock = _FixedClock(DateTime.utc(2026, 11, 28, 18));
  final gameIdPattern = RegExp(r'^[a-z][a-z0-9-]{1,31}$');
  final levelIdPattern = RegExp(r'^[a-z][a-z0-9-]+-[0-9]{3}$');
  final usernamePattern = RegExp(r'^[A-Za-z0-9_]{3,30}$');
  final statKeyPattern = RegExp(r'^[a-z][a-zA-Z0-9_]{0,31}$');

  void assertStatsMapSchema(Object? raw) {
    expect(raw, isA<Map<String, Object?>>());
    final map = raw! as Map<String, Object?>;
    expect(map, isNotEmpty);
    for (final entry in map.entries) {
      expect(statKeyPattern.hasMatch(entry.key), isTrue);
      expect(entry.value, isA<int>());
      expect(entry.value! as int, greaterThanOrEqualTo(0));
    }
  }

  void assertUtcIso8601(Object? raw) {
    expect(raw, isA<String>());
    final parsed = DateTime.parse(raw! as String);
    expect(parsed.isUtc, isTrue);
  }

  group('OpenAPI 3.1 client contract', () {
    test('should_emit_register_and_login_payloads_matching_openapi_schemas_when_authenticating', () async {
      final requests = <HttpRequest>[];
      final client = _ScriptedHttpClient((req) async {
        requests.add(req);
        final status = req.uri.path.endsWith('/register') ? 201 : 200;
        return (
          statusCode: status,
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
              'accessToken': 'eyJhbGciOiJIUzI1NiJ9.payload.sig',
              'tokenType': 'Bearer',
              'expiresIn': 604800,
            },
            'meta': {'timestamp': '2026-11-28T18:00:00.000Z'},
          }),
        );
      });
      final gateway = HttpAccountGateway(client, baseUrl, clock);

      await gateway.register(
        Credentials.forRegistration(
          'player@example.com',
          'hexa_master',
          'correct horse battery staple',
        ),
      );
      await gateway.signIn(
        Credentials.forSignIn(
          'player@example.com',
          'correct horse battery staple',
        ),
      );

      // RegisterRequest: additionalProperties: false, required: email, username, password
      final registerBody =
          jsonDecode(requests[0].body!) as Map<String, Object?>;
      expect(registerBody.keys.toSet(), {'email', 'username', 'password'});
      expect(registerBody.containsKey('role'), isFalse);
      expect(
        usernamePattern.hasMatch(registerBody['username']! as String),
        isTrue,
      );
      expect(
        (registerBody['password']! as String).length,
        inInclusiveRange(12, 128),
      );

      // LoginRequest: additionalProperties: false, required: email, password
      final loginBody = jsonDecode(requests[1].body!) as Map<String, Object?>;
      expect(loginBody.keys.toSet(), {'email', 'password'});
      expect(requests[0].headers['Authorization'], isNull);
      expect(requests[1].headers['Authorization'], isNull);
    });

    test('should_emit_sync_progress_requests_matching_p1_openapi_schema_when_syncing_all_modes', () async {
      final requests = <HttpRequest>[];
      final client = _ScriptedHttpClient((req) async {
        requests.add(req);
        final body = jsonDecode(req.body!) as Map<String, Object?>;
        final gameId = body['gameId']! as String;
        if (gameId == 'hexa-lines' || gameId == 'hexa-merge') {
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': gameId,
                'progressMode': 'ENDLESS',
                'stats': body['stats'],
                'achievedAt': body['achievedAt'],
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
              'gameId': gameId,
              'progressMode': 'LEVELS',
              'levels': body['levels'] ?? const <Object>[],
            },
            'meta': {'timestamp': '2026-11-28T18:00:00.000Z'},
          }),
        );
      });
      final gateway = HttpProgressGateway(client, baseUrl);
      final session = AuthSession(
        '550e8400-e29b-41d4-a716-446655440000',
        'hexa_master',
        'jwt-token',
        DateTime.utc(2026, 12, 5),
      );

      // 1. Endless sync (Hexa Lines)
      await gateway.sync('hexa-lines', [
        (
          gameId: 'hexa-lines',
          levelId: '',
          best: (
            stats: const {'score': 4250},
            achievedAt: DateTime.utc(2026, 11, 28, 17, 40),
          ),
        ),
      ], session);
      // 2. Pull-only sync (Hexa Merge)
      await gateway.sync('hexa-merge', const [], session);
      // 3. Level-based sync (Hexa Fit)
      await gateway.sync('hexa-fit', [
        (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
          best: (
            stats: const {'stars': 3, 'moves': 4, 'seconds': 22},
            achievedAt: DateTime.utc(2026, 11, 28, 16, 10),
          ),
        ),
      ], session);
      // 4. Level-based sync (Hexa Sort)
      await gateway.sync('hexa-sort', [
        (
          gameId: 'hexa-sort',
          levelId: 'hexa-sort-001',
          best: (
            stats: const {'stars': 3, 'moves': 10, 'score': 130},
            achievedAt: DateTime.utc(2026, 11, 28, 16, 25),
          ),
        ),
      ], session);

      for (final req in requests) {
        expect(req.method, 'PUT');
        expect(req.uri.path, '/api/v1/progress/sync');
        expect(req.headers['Authorization'], 'Bearer jwt-token');
        final body = jsonDecode(req.body!) as Map<String, Object?>;
        expect(
          body.keys.every(
            const {'gameId', 'stats', 'achievedAt', 'levels'}.contains,
          ),
          isTrue,
        );
        expect(gameIdPattern.hasMatch(body['gameId']! as String), isTrue);
        // dependentRequired: stats <-> achievedAt
        expect(
          body.containsKey('stats'),
          equals(body.containsKey('achievedAt')),
        );
        // Mutual exclusion: endless fields vs levels
        expect(
          body.containsKey('stats') && body.containsKey('levels'),
          isFalse,
        );
        if (body.containsKey('stats')) {
          assertStatsMapSchema(body['stats']);
          assertUtcIso8601(body['achievedAt']);
        }
        if (body.containsKey('levels')) {
          final levels = body['levels']! as List<Object?>;
          for (final item in levels.cast<Map<String, Object?>>()) {
            expect(item.keys.toSet(), {'levelId', 'stats', 'achievedAt'});
            expect(levelIdPattern.hasMatch(item['levelId']! as String), isTrue);
            assertStatsMapSchema(item['stats']);
            assertUtcIso8601(item['achievedAt']);
          }
        }
      }
    });

    test('should_parse_all_openapi_leaderboard_and_level_examples_when_responses_follow_contract', () async {
      final client = _ScriptedHttpClient((req) async {
        if (req.uri.path == '/api/v1/leaderboards/hexa-lines') {
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': 'hexa-lines',
                'progressMode': 'ENDLESS',
                'entries': [
                  {
                    'rank': 1,
                    'userId': '550e8400-e29b-41d4-a716-446655440000',
                    'username': 'hexa_master',
                    'stats': {'score': 12480},
                    'achievedAt': '2026-11-26T14:20:00.000Z',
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
        if (req.uri.path ==
            '/api/v1/leaderboards/hexa-sort/levels/hexa-sort-001') {
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': 'hexa-sort',
                'levelId': 'hexa-sort-001',
                'entries': [
                  {
                    'rank': 1,
                    'userId': '550e8400-e29b-41d4-a716-446655440000',
                    'username': 'hexa_master',
                    'stats': {'stars': 3, 'moves': 10, 'score': 130},
                    'achievedAt': '2026-11-28T16:25:00.000Z',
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
              'syncedAt': '2026-11-28T18:00:00.000Z',
              'levels': [
                {
                  'formatVersion': 1,
                  'gameId': 'hexa-fit',
                  'levelId': 'hexa-fit-001',
                  'number': 1,
                  'version': 2,
                  'difficulty': 1,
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
                },
              ],
            },
            'meta': {'timestamp': '2026-11-28T18:00:00.000Z'},
          }),
        );
      });

      final leaderboard = HttpLeaderboardGateway(client, baseUrl);
      final levels = HttpLevelGateway(client, baseUrl, const LevelMapper());

      final linesBoard = await leaderboard.fetch('hexa-lines', '', 50, 0);
      final sortLevelBoard = await leaderboard.fetch(
        'hexa-sort',
        'hexa-sort-001',
        50,
        0,
      );
      final levelPage = await levels.fetchSince(null);

      expect(linesBoard.single.score, 12480);
      expect(sortLevelBoard.single.stars, 3);
      expect(sortLevelBoard.single.moves, 10);
      expect(sortLevelBoard.single.score, 130);
      expect(levelPage.levels.single.header.id, 'hexa-fit-001');
      expect(levelPage.levels.single.header.version, 2);
      expect(levelPage.syncedAt, DateTime.utc(2026, 11, 28, 18));
    });
  });
}

class _FixedClock implements IClock {
  const _FixedClock(this._now);
  final DateTime _now;
  @override
  DateTime get now => _now;
}

class _ScriptedHttpClient implements IHttpClient {
  _ScriptedHttpClient(this._handler);
  final Future<HttpResponse> Function(HttpRequest request) _handler;
  @override
  Future<HttpResponse> send(HttpRequest request) => _handler(request);
}
