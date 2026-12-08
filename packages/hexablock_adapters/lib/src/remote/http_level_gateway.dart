import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../levels/level_mapper.dart';
import 'api_envelope.dart';
import 'http_client.dart';

/// HTTP adapter for `GET /levels?updatedAfter=...`
/// (`hexablock-api/docs/openapi.yaml`; FR-14, FR-23, NFR-02, ADR-0009 §4).
///
/// Malformed level entries in the response are discarded individually so one
/// corrupt item never blocks valid levels from the same batch.
class HttpLevelGateway implements ILevelGateway {
  /// Creates the gateway over [client], [baseUrl] and [mapper].
  HttpLevelGateway(
    IHttpClient client,
    Uri baseUrl,
    LevelMapper mapper, {
    Duration timeout = apiRequestTimeout,
  }) : _client = client,
       _baseUrl = baseUrl,
       _mapper = mapper,
       _timeout = timeout;

  final IHttpClient _client;
  final Uri _baseUrl;
  final LevelMapper _mapper;
  final Duration _timeout;

  @override
  Future<LevelPage> fetchSince(DateTime? cursor) async {
    final query = cursor == null
        ? null
        : {'updatedAfter': cursor.toUtc().toIso8601String()};

    final HttpResponse response;
    try {
      response = await _client.send((
        method: 'GET',
        uri: resolveApiUri(_baseUrl, '/levels', query),
        headers: const {'Accept': 'application/json'},
        body: null,
        timeout: _timeout,
      ));
    } on HttpTransportException catch (e) {
      throw mapTransportError(e);
    }

    final data = parseSuccessData(response, expectedStatuses: const {200});
    final syncedAt = parseUtcTimestamp(data['syncedAt'], 'data.syncedAt');
    final rawLevels = data['levels'];
    if (rawLevels is! List) {
      throw RemoteError(
        RemoteErrorKind.server,
        'INVALID_RESPONSE',
        'Levels response missing levels list',
      );
    }

    final documents = <LevelDocument>[];
    for (final raw in rawLevels) {
      if (raw is! Map<String, Object?>) {
        continue;
      }
      final encoded = jsonEncode(raw);
      try {
        final dto = _mapper.parse(encoded);
        final header = _mapper.toHeader(dto);
        documents.add((header: header, document: encoded));
      } on FormatException {
        continue;
      } on InvalidValueError {
        continue;
      }
    }
    return (
      levels: List<LevelDocument>.unmodifiable(documents),
      syncedAt: syncedAt,
    );
  }
}
