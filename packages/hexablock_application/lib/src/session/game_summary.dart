/// One card of the game selector (FR-01).
///
/// The best result and the saved game arrive with progress (E7): until then
/// [hasSavedGame] is false.
class GameSummary {
  /// Creates the summary.
  const GameSummary({
    required this.gameId,
    required this.nameKey,
    required this.hasLevels,
    this.hasSavedGame = false,
  });

  /// The game.
  final String gameId;

  /// The translation key of the game's name.
  final String nameKey;

  /// Whether the game is played level by level.
  final bool hasLevels;

  /// Whether a game in progress is saved (FR-16).
  final bool hasSavedGame;
}
