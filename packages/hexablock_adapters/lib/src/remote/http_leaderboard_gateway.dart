import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'api_envelope.dart';
import 'http_client.dart';

/// HTTP adapter for `GET /leaderboards/{gameId}` and
/// `GET /leaderboards/{gameId}/levels/{levelId}`
/// (`hexablock-api/docs/openapi.yaml`, decision P-1; FR-13, FR-22, NFR-02).
class HttpLeaderboardGateway implements ILeaderboardGateway {
  /// Creates the gateway over [client] and [baseUrl].
  HttpLeaderboardGateway(
    IHttpClient client,
    Uri baseUrl, {
    Duration timeout = apiRequestTimeout,
  }) : _client = client,
       _baseUrl = baseUrl,
       _timeout = timeout;

  final IHttpClient _client;
  final Uri _baseUrl;
  final Duration _timeout;

  @override
  Future<List<LeaderboardEntry>> fetch(
    String gameId,
    String levelId,
    int limit,
    int offset,
  ) async {
    final encodedGame = Uri.encodeComponent(gameId);
    final path = levelId.isEmpty
        ? '/leaderboards/$encodedGame'
        : '/leaderboards/$encodedGame/levels/${Uri.encodeComponent(levelId)}';

    final HttpResponse response;
    try {
      response = await _client.send((
        method: 'GET',
        uri: resolveApiUri(_baseUrl, path, {
          'limit': '$limit',
          'offset': '$offset',
        }),
        headers: const {'Accept': 'application/json'},
        body: null,
        timeout: _timeout,
      ));
    } on HttpTransportException catch (e) {
      throw mapTransportError(e);
    }

    final data = parseSuccessData(response, expectedStatuses: const {200});
    final rawEntries = data['entries'];
    if (rawEntries is! List) {
      throw RemoteError(
        RemoteErrorKind.server,
        'INVALID_RESPONSE',
        'Leaderboard response missing entries list',
      );
    }

    final entries = <LeaderboardEntry>[];
    for (var i = 0; i < rawEntries.length; i++) {
      final item = rawEntries[i];
      if (item is! Map<String, Object?>) {
        throw RemoteError(
          RemoteErrorKind.server,
          'INVALID_RESPONSE',
          'entries[$i] must be an object',
        );
      }
      final rank = item['rank'];
      final userId = item['userId'];
      final username = item['username'];
      final levelsCompleted = item['levelsCompleted'] ?? 0;
      if (rank is! int ||
          userId is! String ||
          username is! String ||
          levelsCompleted is! int) {
        throw RemoteError(
          RemoteErrorKind.server,
          'INVALID_RESPONSE',
          'entries[$i] has invalid rank, userId, username or levelsCompleted',
        );
      }
      final stats = parseStatsMap(item['stats'], 'entries[$i].stats');
      final achievedAt = parseUtcTimestamp(
        item['achievedAt'],
        'entries[$i].achievedAt',
      );
      try {
        entries.add(
          LeaderboardEntry(
            rank,
            userId,
            username,
            stats['score'] ?? 0,
            stats['stars'] ?? 0,
            levelsCompleted,
            stats['moves'] ?? 0,
            stats['seconds'] ?? 0,
            achievedAt,
            false,
          ),
        );
      } on InvalidValueError catch (e) {
        throw RemoteError(
          RemoteErrorKind.server,
          'INVALID_RESPONSE',
          e.message,
        );
      }
    }
    return List.unmodifiable(entries);
  }
}
