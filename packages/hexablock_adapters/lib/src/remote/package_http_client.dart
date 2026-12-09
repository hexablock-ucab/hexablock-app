import 'dart:async';

import 'package:http/http.dart' as http;

import 'http_client.dart';

/// [IHttpClient] adapter backed by `package:http` [http.Client] (ADR-0009,
/// NFR-02).
class PackageHttpClient implements IHttpClient {
  /// Wraps [client] (creating a default [http.Client] when omitted).
  PackageHttpClient([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<HttpResponse> send(HttpRequest request) async {
    final outbound = http.Request(request.method, request.uri)
      ..headers.addAll(request.headers);
    if (request.body != null) {
      outbound.body = request.body!;
    }
    try {
      final streamed = await _client.send(outbound).timeout(request.timeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(request.timeout);
      return (
        statusCode: response.statusCode,
        body: response.body,
        headers: Map<String, String>.unmodifiable(response.headers),
      );
    } on TimeoutException catch (e) {
      throw HttpTransportException(
        HttpTransportFailure.timeout,
        e.message ?? 'request timed out after ${request.timeout.inSeconds}s',
      );
    } catch (e) {
      throw HttpTransportException(HttpTransportFailure.offline, e.toString());
    }
  }

  /// Releases the underlying HTTP client resources.
  void close() => _client.close();
}
