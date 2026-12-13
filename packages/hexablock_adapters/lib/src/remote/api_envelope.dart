import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';

import 'http_client.dart';

/// Default timeout for API requests: exceeds Render's 30–50 s free-tier cold
/// start so background sync survives cold starts cleanly (ADR-0009 §1).
const Duration apiRequestTimeout = Duration(seconds: 60);

/// The deployed API, so that a build made without any option can sign in, sync
/// and rank (C-28). A local server is chosen with
/// `--dart-define=API_BASE_URL=http://localhost:3000/api/v1`.
const String defaultApiBaseUrl =
    'https://hexablock-api-200z.onrender.com/api/v1';

/// Joins [baseUrl] with [endpointPath] (leading slash) and optional
/// [queryParameters], handling trailing slashes cleanly.
Uri resolveApiUri(
  Uri baseUrl,
  String endpointPath, [
  Map<String, String>? queryParameters,
]) {
  final normalizedBase = baseUrl.path.endsWith('/')
      ? baseUrl.path.substring(0, baseUrl.path.length - 1)
      : baseUrl.path;
  final normalizedEndpoint = endpointPath.startsWith('/')
      ? endpointPath
      : '/$endpointPath';
  return baseUrl.replace(
    path: '$normalizedBase$normalizedEndpoint',
    queryParameters: (queryParameters == null || queryParameters.isEmpty)
        ? null
        : queryParameters,
  );
}

/// Parses an FR-25 success envelope (`{ success: true, data: {...}, meta: ... }`)
/// and returns its `data` object, throwing [RemoteError] on non-success status
/// or malformed JSON.
Map<String, Object?> parseSuccessData(
  HttpResponse response, {
  Set<int> expectedStatuses = const {200},
}) {
  if (!expectedStatuses.contains(response.statusCode)) {
    throw parseErrorResponse(response);
  }
  final decoded = _decodeJsonObject(response.body);
  if (decoded == null || decoded['success'] != true) {
    throw RemoteError(
      RemoteErrorKind.server,
      'INVALID_RESPONSE',
      'Unexpected API response envelope (status ${response.statusCode})',
    );
  }
  final data = decoded['data'];
  if (data is! Map<String, Object?>) {
    throw RemoteError(
      RemoteErrorKind.server,
      'INVALID_RESPONSE',
      'API response data field must be a JSON object',
    );
  }
  return data;
}

/// Translates a non-success [HttpResponse] into a [RemoteError] following the
/// FR-25 `ErrorResponseEnvelope` schema in `openapi.yaml`.
RemoteError parseErrorResponse(HttpResponse response) {
  final decoded = _decodeJsonObject(response.body);
  var code = _defaultCodeForStatus(response.statusCode);
  var message = 'API request failed with status ${response.statusCode}';
  final details = <RemoteErrorDetail>[];

  if (decoded != null && decoded['error'] is Map<String, Object?>) {
    final errorObj = decoded['error']! as Map<String, Object?>;
    if (errorObj['code'] is String &&
        (errorObj['code']! as String).isNotEmpty) {
      code = errorObj['code']! as String;
    }
    if (errorObj['message'] is String &&
        (errorObj['message']! as String).isNotEmpty) {
      message = errorObj['message']! as String;
    }
    final rawDetails = errorObj['details'];
    if (rawDetails is List) {
      for (final item in rawDetails) {
        if (item is Map<String, Object?>) {
          final field = item['field'];
          final issue = item['issue'];
          if (field is String && issue is String) {
            details.add((field: field, issue: issue));
          }
        }
      }
    }
  }

  return RemoteError(
    _kindFor(response.statusCode, code),
    code,
    message,
    details,
  );
}

/// Translates a transport-level [HttpTransportException] into a [RemoteError].
RemoteError mapTransportError(HttpTransportException error) =>
    switch (error.failure) {
      HttpTransportFailure.timeout => RemoteError(
        RemoteErrorKind.timeout,
        'TIMEOUT',
        error.message,
      ),
      HttpTransportFailure.offline => RemoteError(
        RemoteErrorKind.offline,
        'OFFLINE',
        error.message,
      ),
    };

/// Parses a `StatsMap` (`Map<String, int>`) from a decoded JSON object.
Map<String, int> parseStatsMap(Object? raw, String fieldName) {
  if (raw is! Map<String, Object?> || raw.isEmpty) {
    throw RemoteError(
      RemoteErrorKind.server,
      'INVALID_RESPONSE',
      '$fieldName must be a non-empty stats object',
    );
  }
  final stats = <String, int>{};
  for (final entry in raw.entries) {
    final value = entry.value;
    if (value is! int || value < 0) {
      throw RemoteError(
        RemoteErrorKind.server,
        'INVALID_RESPONSE',
        '$fieldName.${entry.key} must be a non-negative integer',
      );
    }
    stats[entry.key] = value;
  }
  return Map.unmodifiable(stats);
}

/// Parses an ISO-8601 timestamp string into a UTC [DateTime].
DateTime parseUtcTimestamp(Object? raw, String fieldName) {
  if (raw is! String) {
    throw RemoteError(
      RemoteErrorKind.server,
      'INVALID_RESPONSE',
      '$fieldName must be an ISO-8601 date-time string',
    );
  }
  try {
    return DateTime.parse(raw).toUtc();
  } on FormatException {
    throw RemoteError(
      RemoteErrorKind.server,
      'INVALID_RESPONSE',
      '$fieldName is not a valid ISO-8601 date-time string',
    );
  }
}

Map<String, Object?>? _decodeJsonObject(String body) {
  if (body.trim().isEmpty) {
    return null;
  }
  try {
    final decoded = jsonDecode(body);
    return decoded is Map<String, Object?> ? decoded : null;
  } on FormatException {
    return null;
  }
}

String _defaultCodeForStatus(int statusCode) => switch (statusCode) {
  400 => 'VALIDATION_ERROR',
  401 => 'UNAUTHORIZED',
  403 => 'FORBIDDEN',
  404 => 'NOT_FOUND',
  409 => 'CONFLICT',
  429 => 'TOO_MANY_REQUESTS',
  503 => 'SERVICE_UNAVAILABLE',
  _ => 'INTERNAL_ERROR',
};

RemoteErrorKind _kindFor(int statusCode, String code) {
  if (statusCode == 401) {
    return code == 'INVALID_CREDENTIALS'
        ? RemoteErrorKind.invalidCredentials
        : RemoteErrorKind.unauthorized;
  }
  if (statusCode == 409) {
    if (code == 'EMAIL_TAKEN') {
      return RemoteErrorKind.emailTaken;
    }
    if (code == 'USERNAME_TAKEN') {
      return RemoteErrorKind.usernameTaken;
    }
    return RemoteErrorKind.conflict;
  }
  if (statusCode == 400) {
    return RemoteErrorKind.validation;
  }
  if (statusCode == 429) {
    return RemoteErrorKind.tooManyRequests;
  }
  if (statusCode == 404) {
    return RemoteErrorKind.notFound;
  }
  return RemoteErrorKind.server;
}
