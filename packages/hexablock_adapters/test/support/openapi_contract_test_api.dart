import 'dart:convert';
import 'dart:io';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:json_schema/json_schema.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'openapi_contract_mother.dart';

/// Testing API that loads the synced OpenAPI 3.1 contract from
/// `test/contract/openapi.yaml` and validates outbound gateway requests and
/// inbound contract examples using JSON Schema 2020-12 (`C-26`, decision P-3).
class OpenApiContractTestApi {
  OpenApiContractTestApi._(this._document, this._clock);

  factory OpenApiContractTestApi.create({IClock? clock}) {
    final document = _loadOpenApiDocument();
    return OpenApiContractTestApi._(
      document,
      clock ?? OpenApiContractMother.fixedClock(),
    );
  }

  static Map<String, Object?>? _cachedDocument;

  final Map<String, Object?> _document;
  final IClock _clock;

  HttpRequest? _capturedRequest;
  HttpResponse? _configuredResponse;
  AuthSession? _session;
  SyncAnswer? _syncAnswer;
  List<LeaderboardEntry>? _leaderboard;
  LevelPage? _levelPage;
  Object? _caughtError;
  ValidationResults? _rawValidationResult;

  /// Configures the fake HTTP transport to reply with the exact response
  /// example declared in `openapi.yaml` after validating that example against
  /// its OpenAPI 3.1 response JSON Schema.
  OpenApiContractTestApi givenContractResponseExample({
    required String path,
    required String method,
    required String statusCode,
    required String exampleName,
  }) {
    final responseObj = _resolveResponseObject(path, method, statusCode);
    final media = _jsonMediaType(responseObj);
    final schemaNode = _asStringMap(media['schema']);
    final examples = _asStringMap(media['examples']);
    final exampleObj = _asStringMap(examples[exampleName]);
    final exampleValue = exampleObj['value'];

    final results = _validateWithSchema(schemaNode, exampleValue);
    expect(
      results.isValid,
      isTrue,
      reason:
          'Contract example $method $path [$statusCode/$exampleName] '
          'failed schema validation: ${results.errors}',
    );

    _configuredResponse = (
      statusCode: int.parse(statusCode),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode(exampleValue),
    );
    _resetCapturedOutcome();
    return this;
  }

  Future<void> whenRegistering(Credentials credentials) async {
    await _runAct(() async {
      final gateway = HttpAccountGateway(
        _recordingClient(),
        OpenApiContractMother.baseUrl,
        _clock,
      );
      _session = await gateway.register(credentials);
    });
  }

  Future<void> whenSigningIn(Credentials credentials) async {
    await _runAct(() async {
      final gateway = HttpAccountGateway(
        _recordingClient(),
        OpenApiContractMother.baseUrl,
        _clock,
      );
      _session = await gateway.signIn(credentials);
    });
  }

  Future<void> whenSyncingProgress(
    String gameId,
    List<ProgressRecord> local,
    AuthSession session,
  ) async {
    await _runAct(() async {
      final gateway = HttpProgressGateway(
        _recordingClient(),
        OpenApiContractMother.baseUrl,
      );
      _syncAnswer = await gateway.sync(gameId, local, session);
    });
  }

  Future<void> whenFetchingLeaderboard(
    String gameId, {
    String levelId = '',
    int limit = 50,
    int offset = 0,
  }) async {
    await _runAct(() async {
      final gateway = HttpLeaderboardGateway(
        _recordingClient(),
        OpenApiContractMother.baseUrl,
      );
      _leaderboard = await gateway.fetch(gameId, levelId, limit, offset);
    });
  }

  Future<void> whenFetchingLevels({DateTime? cursor}) async {
    await _runAct(() async {
      final gateway = HttpLevelGateway(
        _recordingClient(),
        OpenApiContractMother.baseUrl,
        const LevelMapper(),
      );
      _levelPage = await gateway.fetchSince(cursor);
    });
  }

  void whenValidatingPayloadAgainstRequestBody({
    required String path,
    required String method,
    required Object? payload,
  }) {
    final operation = _operation(path, method);
    final requestBody = _asStringMap(operation['requestBody']);
    final media = _jsonMediaType(requestBody);
    final schemaNode = _asStringMap(media['schema']);
    _rawValidationResult = _validateWithSchema(schemaNode, payload);
  }

  /// Validates the captured outbound HTTP request against the OpenAPI 3.1
  /// operation: HTTP method, path template, path/query parameter schemas,
  /// security header requirement, and JSON Schema 2020-12 `requestBody`.
  void thenOutboundRequestMatchesContract({
    required String path,
    required String method,
  }) {
    final req = _capturedRequest;
    expect(req, isNotNull, reason: 'No outbound HTTP request was captured');
    final captured = req!;
    final operation = _operation(path, method);

    expect(captured.method.toLowerCase(), method.toLowerCase());

    final pathParams = _extractPathParameters(
      templatePath: path,
      actualUri: captured.uri,
    );
    _assertParametersMatchSchema(operation, pathParams, captured.uri);
    _assertSecurityMatchesContract(operation, captured.headers);

    if (operation.containsKey('requestBody')) {
      expect(captured.body, isNotNull, reason: 'Expected JSON request body');
      final decodedBody = jsonDecode(captured.body!);
      final requestBody = _asStringMap(operation['requestBody']);
      final media = _jsonMediaType(requestBody);
      final schemaNode = _asStringMap(media['schema']);
      final results = _validateWithSchema(schemaNode, decodedBody);
      expect(
        results.isValid,
        isTrue,
        reason:
            'Outbound $method $path body violated OpenAPI schema: '
            '${results.errors}\nBody: ${captured.body}',
      );
    } else {
      expect(captured.body, isNull);
    }
  }

  void thenSessionWasParsed({
    required String userId,
    required String username,
    required Duration expectedLifetime,
  }) {
    expect(_caughtError, isNull);
    final session = _session;
    expect(session, isNotNull);
    expect(session!.userId, userId);
    expect(session.username, username);
    expect(session.accessToken, isNotEmpty);
    expect(session.expiresAt, _clock.now.toUtc().add(expectedLifetime));
  }

  void thenSyncSucceededWithRecords({
    required int count,
    String? firstGameId,
    String? firstLevelId,
    Map<String, int>? firstStats,
  }) {
    expect(_caughtError, isNull);
    final answer = _syncAnswer;
    expect(answer, isNotNull);
    expect(answer!.authorized, isTrue);
    expect(answer.merged, hasLength(count));
    if (count > 0) {
      final first = answer.merged.first;
      if (firstGameId != null) {
        expect(first.gameId, firstGameId);
      }
      if (firstLevelId != null) {
        expect(first.levelId, firstLevelId);
      }
      if (firstStats != null) {
        expect(first.best.stats, firstStats);
      }
    }
  }

  void thenLeaderboardWasParsed({
    required int entryCount,
    required String topUsername,
    int? topScore,
    int? topStars,
    int? topMoves,
    int? topSeconds,
    int? topLevelsCompleted,
  }) {
    expect(_caughtError, isNull);
    final entries = _leaderboard;
    expect(entries, isNotNull);
    expect(entries, hasLength(entryCount));
    final first = entries!.first;
    expect(first.rank, 1);
    expect(first.username, topUsername);
    if (topScore != null) {
      expect(first.score, topScore);
    }
    if (topStars != null) {
      expect(first.stars, topStars);
    }
    if (topMoves != null) {
      expect(first.moves, topMoves);
    }
    if (topSeconds != null) {
      expect(first.seconds, topSeconds);
    }
    if (topLevelsCompleted != null) {
      expect(first.levelsCompleted, topLevelsCompleted);
    }
  }

  void thenLevelPageWasParsed({
    required int levelCount,
    required String firstLevelId,
    required int firstVersion,
    required DateTime syncedAt,
  }) {
    expect(_caughtError, isNull);
    final page = _levelPage;
    expect(page, isNotNull);
    expect(page!.syncedAt, syncedAt);
    expect(page.levels, hasLength(levelCount));
    expect(page.levels.first.header.id, firstLevelId);
    expect(page.levels.first.header.version, firstVersion);
  }

  void thenRemoteErrorWasThrown({
    required RemoteErrorKind kind,
    required String code,
  }) {
    expect(_caughtError, isA<RemoteError>());
    final error = _caughtError! as RemoteError;
    expect(error.kind, kind);
    expect(error.code, code);
  }

  void thenLevelsWereRejected(Set<String> levelIds) {
    expect(_caughtError, isA<ProgressRejected>());
    expect((_caughtError! as ProgressRejected).levelIds, levelIds);
  }

  void thenSchemaRejectedPayload() {
    expect(_rawValidationResult, isNotNull);
    expect(_rawValidationResult!.isValid, isFalse);
    expect(_rawValidationResult!.errors, isNotEmpty);
  }

  Future<void> _runAct(Future<void> Function() action) async {
    _resetCapturedOutcome();
    try {
      await action();
    } on RemoteError catch (error) {
      _caughtError = error;
    } on ProgressRejected catch (error) {
      _caughtError = error;
    }
  }

  void _resetCapturedOutcome() {
    _capturedRequest = null;
    _session = null;
    _syncAnswer = null;
    _leaderboard = null;
    _levelPage = null;
    _caughtError = null;
    _rawValidationResult = null;
  }

  IHttpClient _recordingClient() => _RecordingHttpClient((request) async {
    _capturedRequest = request;
    final response = _configuredResponse;
    if (response == null) {
      throw StateError('Call givenContractResponseExample before the act.');
    }
    return response;
  });

  Map<String, Object?> _operation(String path, String method) {
    final paths = _asStringMap(_document['paths']);
    final pathItem = _asStringMap(paths[path]);
    return _asStringMap(pathItem[method.toLowerCase()]);
  }

  Map<String, Object?> _resolveResponseObject(
    String path,
    String method,
    String statusCode,
  ) {
    final operation = _operation(path, method);
    final responses = _asStringMap(operation['responses']);
    final raw = _asStringMap(responses[statusCode]);
    if (raw.containsKey(r'$ref')) {
      return _resolveInternalRef(raw[r'$ref']! as String);
    }
    return raw;
  }

  Map<String, Object?> _resolveInternalRef(String pointer) {
    expect(pointer.startsWith('#/'), isTrue);
    final segments = pointer.substring(2).split('/');
    Object? current = _document;
    for (final segment in segments) {
      final decoded = segment.replaceAll('~1', '/').replaceAll('~0', '~');
      current = _asStringMap(current)[decoded];
    }
    return _asStringMap(current);
  }

  Map<String, Object?> _jsonMediaType(Map<String, Object?> holder) {
    final content = _asStringMap(holder['content']);
    return _asStringMap(content['application/json']);
  }

  ValidationResults _validateWithSchema(
    Map<String, Object?> schemaNode,
    Object? value,
  ) {
    final components = _asStringMap(_document['components']);
    final schemas = _asStringMap(components['schemas']);
    final rootSchema = <String, Object?>{
      r'$schema': 'https://json-schema.org/draft/2020-12/schema',
      'components': <String, Object?>{'schemas': schemas},
      ...schemaNode,
    };

    final validator = JsonSchema.create(
      rootSchema,
      schemaVersion: SchemaVersion.draft2020_12,
      fetchedFromUri: Uri.parse('https://hexablock.local/docs/openapi.yaml'),
      refProvider: RefProvider.sync(_resolveExternalRef),
    );
    return validator.validate(value, validateFormats: true);
  }

  /// Resolves the single external schema reference in `openapi.yaml`
  /// (`./schemas/level.schema.json`) without network access; `HttpLevelGateway`
  /// parses every level item through `LevelMapper` for full structural checks.
  static Map<String, Object?> _resolveExternalRef(String ref) {
    if (ref.endsWith('level.schema.json')) {
      return const <String, Object?>{
        'type': 'object',
        'required': <String>[
          'formatVersion',
          'gameId',
          'levelId',
          'number',
          'version',
          'difficulty',
          'board',
          'payload',
        ],
      };
    }
    throw ArgumentError('Unexpected external \$ref in OpenAPI contract: $ref');
  }

  Map<String, String> _extractPathParameters({
    required String templatePath,
    required Uri actualUri,
  }) {
    final basePath = OpenApiContractMother.baseUrl.path;
    expect(actualUri.path.startsWith(basePath), isTrue);
    final relativePath = actualUri.path.substring(basePath.length);

    final templateSegments = templatePath
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList();
    final actualSegments = relativePath
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList();
    expect(actualSegments, hasLength(templateSegments.length));

    final extracted = <String, String>{};
    for (var i = 0; i < templateSegments.length; i++) {
      final templateSeg = templateSegments[i];
      final actualSeg = Uri.decodeComponent(actualSegments[i]);
      if (templateSeg.startsWith('{') && templateSeg.endsWith('}')) {
        final paramName = templateSeg.substring(1, templateSeg.length - 1);
        extracted[paramName] = actualSeg;
      } else {
        expect(actualSeg, templateSeg);
      }
    }
    return extracted;
  }

  void _assertParametersMatchSchema(
    Map<String, Object?> operation,
    Map<String, String> pathParams,
    Uri actualUri,
  ) {
    final rawParams = operation['parameters'];
    if (rawParams is! List<Object?>) {
      expect(actualUri.queryParameters, isEmpty);
      return;
    }

    final allowedQueryNames = <String>{};
    for (final item in rawParams) {
      var param = _asStringMap(item);
      if (param.containsKey(r'$ref')) {
        param = _resolveInternalRef(param[r'$ref']! as String);
      }
      final name = param['name']! as String;
      final location = param['in']! as String;
      final requiredParam = param['required'] == true;
      final schemaNode = _asStringMap(param['schema']);

      if (location == 'path') {
        expect(pathParams.containsKey(name), isTrue);
        final coerced = _coerceParameterValue(pathParams[name]!, schemaNode);
        final results = _validateWithSchema(schemaNode, coerced);
        expect(
          results.isValid,
          isTrue,
          reason: 'Path parameter "$name" violated schema: ${results.errors}',
        );
      } else if (location == 'query') {
        allowedQueryNames.add(name);
        final rawValue = actualUri.queryParameters[name];
        if (rawValue == null) {
          expect(requiredParam, isFalse);
          continue;
        }
        final coerced = _coerceParameterValue(rawValue, schemaNode);
        final results = _validateWithSchema(schemaNode, coerced);
        expect(
          results.isValid,
          isTrue,
          reason: 'Query parameter "$name" violated schema: ${results.errors}',
        );
      }
    }

    for (final sentQueryKey in actualUri.queryParameters.keys) {
      expect(
        allowedQueryNames.contains(sentQueryKey),
        isTrue,
        reason: 'Unexpected query parameter "$sentQueryKey"',
      );
    }
  }

  Object _coerceParameterValue(String raw, Map<String, Object?> schemaNode) {
    final type = schemaNode['type'];
    if (type == 'integer') {
      return int.tryParse(raw) ?? raw;
    }
    return raw;
  }

  void _assertSecurityMatchesContract(
    Map<String, Object?> operation,
    Map<String, String> headers,
  ) {
    final security = operation['security'];
    if (security is List<Object?> && security.isEmpty) {
      expect(headers['Authorization'], isNull);
      return;
    }
    if (security is List<Object?> && security.isNotEmpty) {
      final authHeader = headers['Authorization'];
      expect(authHeader, isNotNull);
      expect(authHeader!.startsWith('Bearer '), isTrue);
    }
  }

  static Map<String, Object?> _loadOpenApiDocument() {
    if (_cachedDocument != null) {
      return _cachedDocument!;
    }
    const candidates = <String>[
      'test/contract/openapi.yaml',
      'packages/hexablock_adapters/test/contract/openapi.yaml',
    ];
    for (final candidate in candidates) {
      final file = File(candidate);
      if (file.existsSync()) {
        final raw = loadYaml(file.readAsStringSync());
        final normalized = _asStringMap(_toPlainJson(raw));
        _cachedDocument = normalized;
        return normalized;
      }
    }
    throw StateError(
      'OpenAPI contract copy not found. Expected test/contract/openapi.yaml.',
    );
  }

  static Object? _toPlainJson(Object? node) {
    if (node is YamlMap) {
      return <String, Object?>{
        for (final entry in node.entries)
          entry.key.toString(): _toPlainJson(entry.value),
      };
    }
    if (node is YamlList) {
      return <Object?>[for (final item in node) _toPlainJson(item)];
    }
    return node;
  }

  static Map<String, Object?> _asStringMap(Object? value) {
    if (value is Map<String, Object?>) {
      return value;
    }
    throw StateError('Expected Map<String, Object?>, got ${value.runtimeType}');
  }
}

class _RecordingHttpClient implements IHttpClient {
  _RecordingHttpClient(this._handler);

  final Future<HttpResponse> Function(HttpRequest request) _handler;

  @override
  Future<HttpResponse> send(HttpRequest request) => _handler(request);
}
