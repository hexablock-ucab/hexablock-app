/// A progress table row with primitives only (ADR-0007, P-1).
///
/// [ownerId] is empty for the guest owner; [levelId] is empty for endless
/// games; [stats] is a JSON map of statistic name to integer; [achievedAt] is
/// an ISO-8601 UTC timestamp.
class ProgressDto {
  /// Creates a progress row DTO.
  const ProgressDto({
    required this.ownerId,
    required this.gameId,
    required this.levelId,
    required this.stats,
    required this.achievedAt,
  });

  /// Account user id, or empty string for the guest owner.
  final String ownerId;

  /// Variant identifier.
  final String gameId;

  /// Level identifier, or empty string for endless variants.
  final String levelId;

  /// Encoded JSON object mapping stat name to integer.
  final String stats;

  /// ISO-8601 UTC timestamp of when the result was reached.
  final String achievedAt;
}
