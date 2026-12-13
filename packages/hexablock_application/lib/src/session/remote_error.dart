/// Categories of remote API failures translated from HTTP responses and
/// transport errors into application-level outcomes (FR-11, FR-15, FR-25).
enum RemoteErrorKind {
  /// No network connection or unreachable host.
  offline,

  /// The request timed out waiting for the server.
  timeout,

  /// Missing, malformed, or expired Bearer JWT (`401 UNAUTHORIZED`).
  unauthorized,

  /// Wrong email or password (`401 INVALID_CREDENTIALS`).
  invalidCredentials,

  /// Email is already registered (`409 EMAIL_TAKEN`).
  emailTaken,

  /// Username is already taken (`409 USERNAME_TAKEN`).
  usernameTaken,

  /// Input or payload validation failed (`400 VALIDATION_ERROR`).
  validation,

  /// Requested resource was not found (`404`).
  notFound,

  /// Conflict other than email/username duplication (`409`).
  conflict,

  /// Too many requests in a short time (`429`).
  tooManyRequests,

  /// Unexpected server failure or unavailable dependency (`5xx`).
  server,
}

/// One field-level detail returned inside an API error envelope (FR-25).
typedef RemoteErrorDetail = ({String field, String issue});

/// Domain/application error produced by remote gateways when an API call fails
/// or cannot reach the server (FR-11, FR-15, FR-25, ADR-0009).
class RemoteError implements Exception {
  /// Creates a remote error with its [kind], machine [code], human [message]
  /// and optional field [details].
  RemoteError(
    RemoteErrorKind kind,
    String code,
    String message, [
    List<RemoteErrorDetail> details = const [],
  ]) : _kind = kind,
       _code = code,
       _message = message,
       _details = List.unmodifiable(details);

  final RemoteErrorKind _kind;
  final String _code;
  final String _message;
  final List<RemoteErrorDetail> _details;

  /// Whether the server was never reached, so trying later may work.
  bool get isUnreachable =>
      _kind == RemoteErrorKind.offline || _kind == RemoteErrorKind.timeout;

  /// The category of failure.
  RemoteErrorKind get kind => _kind;

  /// The API error code (or a synthetic transport code such as `OFFLINE`).
  String get code => _code;

  /// Human-readable error message.
  String get message => _message;

  /// Field-level failure details from the API envelope.
  List<RemoteErrorDetail> get details => _details;

  @override
  String toString() => 'RemoteError($_kind, $_code): $_message';
}
