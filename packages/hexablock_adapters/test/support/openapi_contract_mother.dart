import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Builds valid domain objects for OpenAPI contract tests against the HTTP
/// gateways (`AGENTS.md` §5 Object Mother).
class OpenApiContractMother {
  const OpenApiContractMother._();

  static final Uri baseUrl = Uri.parse('https://api.hexablock.example/api/v1');

  static IClock fixedClock([DateTime? instant]) =>
      _FixedClock(instant ?? DateTime.utc(2026, 11, 28, 18));

  static Credentials registrationCredentials({
    String email = 'player@example.com',
    String username = 'hexa_master',
    String password = 'correct horse battery staple',
  }) => Credentials.forRegistration(email, username, password);

  static Credentials signInCredentials({
    String email = 'player@example.com',
    String password = 'correct horse battery staple',
  }) => Credentials.forSignIn(email, password);

  static AuthSession activeSession({
    String userId = '550e8400-e29b-41d4-a716-446655440000',
    String username = 'hexa_master',
    String accessToken = 'eyJhbGciOiJIUzI1NiJ9.payload.sig',
    DateTime? expiresAt,
  }) => AuthSession(
    userId,
    username,
    accessToken,
    expiresAt ?? DateTime.utc(2026, 12, 5, 18),
  );

  static List<ProgressRecord> endlessProgress({
    String gameId = 'hexa-lines',
    int score = 4250,
    DateTime? achievedAt,
  }) => [
    (
      gameId: gameId,
      levelId: '',
      best: (
        stats: {'score': score},
        achievedAt: achievedAt ?? DateTime.utc(2026, 11, 28, 17, 40),
      ),
    ),
  ];

  static List<ProgressRecord> fitProgress({
    String levelId = 'hexa-fit-001',
    int stars = 3,
    int moves = 4,
    int seconds = 22,
    DateTime? achievedAt,
  }) => [
    (
      gameId: 'hexa-fit',
      levelId: levelId,
      best: (
        stats: {'stars': stars, 'moves': moves, 'seconds': seconds},
        achievedAt: achievedAt ?? DateTime.utc(2026, 11, 28, 16, 10),
      ),
    ),
  ];

  static List<ProgressRecord> sortProgress({
    String levelId = 'hexa-sort-001',
    int stars = 3,
    int moves = 10,
    int score = 130,
    DateTime? achievedAt,
  }) => [
    (
      gameId: 'hexa-sort',
      levelId: levelId,
      best: (
        stats: {'stars': stars, 'moves': moves, 'score': score},
        achievedAt: achievedAt ?? DateTime.utc(2026, 11, 28, 16, 25),
      ),
    ),
  ];

  static DateTime levelSyncCursor() => DateTime.utc(2026, 11, 28, 18);
}

class _FixedClock implements IClock {
  const _FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime get now => _now;
}
