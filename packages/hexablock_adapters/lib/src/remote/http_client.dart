/// Outbound HTTP request sent through [IHttpClient] (layer 3 port, NFR-02).
typedef HttpRequest = ({
  String method,
  Uri uri,
  Map<String, String> headers,
  String? body,
  Duration timeout,
});

/// Raw HTTP response returned by [IHttpClient].
typedef HttpResponse = ({
  int statusCode,
  String body,
  Map<String, String> headers,
});

/// Transport-level failure before a valid HTTP response arrives.
enum HttpTransportFailure {
  /// Host unreachable, DNS error, socket closed, or no connectivity.
  offline,

  /// The request exceeded its configured timeout.
  timeout,
}

/// Thrown by [IHttpClient] implementations when a request fails at the
/// transport layer (offline, socket error, or timeout).
class HttpTransportException implements Exception {
  /// Creates a transport exception.
  const HttpTransportException(this.failure, this.message);

  /// Whether the transport failed due to offline/network error or timeout.
  final HttpTransportFailure failure;

  /// Diagnostic description.
  final String message;

  @override
  String toString() => 'HttpTransportException($failure): $message';
}

/// Layer-3 HTTP transport port so the remote gateways stay pure Dart and
/// fully testable without touching the network (NFR-02, C-23d).
abstract interface class IHttpClient {
  /// Sends [request] and returns its [HttpResponse], or throws
  /// [HttpTransportException] on connectivity or timeout failure.
  Future<HttpResponse> send(HttpRequest request);
}
