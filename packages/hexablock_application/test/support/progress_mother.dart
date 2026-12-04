import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Object Mother for progress, levels and auth sessions (AGENTS.md §5).
abstract final class ProgressMother {
  /// Default UTC instant used by tests.
  static final DateTime baseTime = DateTime.utc(2026, 12, 4, 12);

  /// A valid level header for [gameId] at [number].
  static LevelHeader levelHeader(
    String gameId,
    int number, {
    int version = 1,
    int difficulty = 1,
  }) => LevelHeader(
    id: '$gameId-${number.toString().padLeft(3, '0')}',
    gameId: gameId,
    number: number,
    version: version,
    difficulty: difficulty,
  );

  /// A progress record for an endless game.
  static ProgressRecord endlessScore(
    String gameId,
    int score, {
    DateTime? at,
  }) => (
    gameId: gameId,
    levelId: '',
    best: (stats: {'score': score}, achievedAt: at ?? baseTime),
  );

  /// A progress record for a level-based game.
  static ProgressRecord levelStars(
    String gameId,
    String levelId,
    int stars, {
    int moves = 2,
    int? seconds,
    DateTime? at,
  }) => (
    gameId: gameId,
    levelId: levelId,
    best: (
      stats: {'stars': stars, 'moves': moves, 'seconds': ?seconds},
      achievedAt: at ?? baseTime,
    ),
  );

  /// A valid signed-in session expiring at [expiresAt].
  static AuthSession authSession({
    String userId = 'user-1',
    String username = 'player1',
    String token = 'token-abc',
    DateTime? expiresAt,
  }) => AuthSession(
    userId,
    username,
    token,
    expiresAt ?? baseTime.add(const Duration(hours: 1)),
  );
}
