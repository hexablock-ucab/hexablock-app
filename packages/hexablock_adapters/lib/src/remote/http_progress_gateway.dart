import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';

import 'api_envelope.dart';
import 'http_client.dart';

/// HTTP adapter for `PUT /progress/sync` (`hexablock-api/docs/openapi.yaml`,
/// decision P-1 generic `stats` maps; FR-12, FR-21, NFR-02, ADR-0009).
class HttpProgressGateway implements IProgressGateway {
  /// Creates the gateway over [client] and [baseUrl].
  HttpProgressGateway(
    IHttpClient client,
    Uri baseUrl, {
    this._timeout = apiRequestTimeout,
  }) : _client = client,
       _baseUrl = baseUrl;

  static final RegExp _levelPath = RegExp(r'^levels\[(\d+)\]');

  final IHttpClient _client;
  final Uri _baseUrl;
  final Duration _timeout;

  @override
  Future<SyncAnswer> sync(
    String gameId,
    List<ProgressRecord> local,
    AuthSession session,
  ) async {
    final body = _encodeRequest(gameId, local);
    final HttpResponse response;
    try {
      response = await _client.send((
        method: 'PUT',
        uri: resolveApiUri(_baseUrl, '/progress/sync'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode(body),
        timeout: _timeout,
      ));
    } on HttpTransportException catch (e) {
      throw mapTransportError(e);
    }

    if (response.statusCode == 401) {
      return (authorized: false, merged: const <ProgressRecord>[]);
    }

    final Map<String, Object?> data;
    try {
      data = parseSuccessData(response, expectedStatuses: const {200});
    } on RemoteError catch (error) {
      final rejected = _rejectedLevels(error, local);
      if (rejected.isEmpty) {
        rethrow;
      }
      throw ProgressRejected(rejected);
    }
    return (authorized: true, merged: _decodeGameProgress(gameId, data));
  }

  // The API names a refused entry by its path in the body, `levels[3]…`.
  Set<String> _rejectedLevels(RemoteError error, List<ProgressRecord> sent) {
    if (error.kind != RemoteErrorKind.validation &&
        error.kind != RemoteErrorKind.notFound) {
      return const {};
    }
    return {
      for (final detail in error.details)
        if (_levelPath.firstMatch(detail.field) case final match?)
          if (int.parse(match.group(1)!) < sent.length)
            sent[int.parse(match.group(1)!)].levelId,
    };
  }

  Map<String, Object?> _encodeRequest(
    String gameId,
    List<ProgressRecord> local,
  ) {
    if (local.isEmpty) {
      return {'gameId': gameId};
    }
    if (local.length == 1 && local.first.levelId.isEmpty) {
      final endless = local.first;
      return {
        'gameId': gameId,
        'stats': endless.best.stats,
        'achievedAt': endless.best.achievedAt.toUtc().toIso8601String(),
      };
    }
    return {
      'gameId': gameId,
      'levels': [
        for (final record in local)
          {
            'levelId': record.levelId,
            'stats': record.best.stats,
            'achievedAt': record.best.achievedAt.toUtc().toIso8601String(),
          },
      ],
    };
  }

  List<ProgressRecord> _decodeGameProgress(
    String fallbackGameId,
    Map<String, Object?> data,
  ) {
    final gameId = data['gameId'] is String
        ? data['gameId']! as String
        : fallbackGameId;
    final progressMode = data['progressMode'];

    if (progressMode == 'ENDLESS') {
      final rawStats = data['stats'];
      final rawAchievedAt = data['achievedAt'];
      if (rawStats == null || rawAchievedAt == null) {
        return const [];
      }
      final stats = parseStatsMap(rawStats, 'data.stats');
      final achievedAt = parseUtcTimestamp(rawAchievedAt, 'data.achievedAt');
      return List.unmodifiable([
        (
          gameId: gameId,
          levelId: '',
          best: (stats: stats, achievedAt: achievedAt),
        ),
      ]);
    }

    if (progressMode == 'LEVELS') {
      final rawLevels = data['levels'];
      if (rawLevels is! List) {
        throw RemoteError(
          RemoteErrorKind.server,
          'INVALID_RESPONSE',
          'LEVELS progress response must contain a levels list',
        );
      }
      final records = <ProgressRecord>[];
      for (var i = 0; i < rawLevels.length; i++) {
        final item = rawLevels[i];
        if (item is! Map<String, Object?>) {
          throw RemoteError(
            RemoteErrorKind.server,
            'INVALID_RESPONSE',
            'levels[$i] must be an object',
          );
        }
        final levelId = item['levelId'];
        if (levelId is! String || levelId.isEmpty) {
          throw RemoteError(
            RemoteErrorKind.server,
            'INVALID_RESPONSE',
            'levels[$i].levelId must be a non-empty string',
          );
        }
        final stats = parseStatsMap(item['stats'], 'levels[$i].stats');
        final achievedAt = parseUtcTimestamp(
          item['achievedAt'],
          'levels[$i].achievedAt',
        );
        records.add((
          gameId: gameId,
          levelId: levelId,
          best: (stats: stats, achievedAt: achievedAt),
        ));
      }
      return List.unmodifiable(records);
    }

    throw RemoteError(
      RemoteErrorKind.server,
      'INVALID_RESPONSE',
      'Unknown progressMode "$progressMode"',
    );
  }
}
