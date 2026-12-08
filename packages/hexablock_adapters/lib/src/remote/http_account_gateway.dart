import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'api_envelope.dart';
import 'http_client.dart';

/// HTTP adapter for `POST /auth/register` and `POST /auth/login`
/// (`hexablock-api/docs/openapi.yaml`; FR-11, FR-20, NFR-02).
class HttpAccountGateway implements IAccountGateway {
  /// Creates the gateway over [client], [baseUrl] and [clock].
  HttpAccountGateway(
    IHttpClient client,
    Uri baseUrl,
    IClock clock, {
    Duration timeout = apiRequestTimeout,
  }) : _client = client,
       _baseUrl = baseUrl,
       _clock = clock,
       _timeout = timeout;

  final IHttpClient _client;
  final Uri _baseUrl;
  final IClock _clock;
  final Duration _timeout;

  @override
  Future<AuthSession> register(Credentials credentials) async {
    final response = await _postJson('/auth/register', {
      'email': credentials.email,
      'username': credentials.username,
      'password': credentials.password,
    });
    final data = parseSuccessData(response, expectedStatuses: const {201});
    return _parseAuthSession(data);
  }

  @override
  Future<AuthSession> signIn(Credentials credentials) async {
    final response = await _postJson('/auth/login', {
      'email': credentials.email,
      'password': credentials.password,
    });
    final data = parseSuccessData(response, expectedStatuses: const {200});
    return _parseAuthSession(data);
  }

  Future<HttpResponse> _postJson(
    String path,
    Map<String, Object?> payload,
  ) async {
    try {
      return await _client.send((
        method: 'POST',
        uri: resolveApiUri(_baseUrl, path),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
        timeout: _timeout,
      ));
    } on HttpTransportException catch (e) {
      throw mapTransportError(e);
    }
  }

  AuthSession _parseAuthSession(Map<String, Object?> data) {
    final user = data['user'];
    final accessToken = data['accessToken'];
    final expiresIn = data['expiresIn'];
    if (user is! Map<String, Object?> ||
        accessToken is! String ||
        expiresIn is! int ||
        expiresIn < 1) {
      throw RemoteError(
        RemoteErrorKind.server,
        'INVALID_RESPONSE',
        'Auth response missing user, accessToken or expiresIn',
      );
    }
    final userId = user['userId'];
    final username = user['username'];
    if (userId is! String || username is! String) {
      throw RemoteError(
        RemoteErrorKind.server,
        'INVALID_RESPONSE',
        'Auth response user missing userId or username',
      );
    }
    try {
      return AuthSession(
        userId,
        username,
        accessToken,
        _clock.now.toUtc().add(Duration(seconds: expiresIn)),
      );
    } on InvalidValueError catch (e) {
      throw RemoteError(RemoteErrorKind.server, 'INVALID_RESPONSE', e.message);
    }
  }
}
