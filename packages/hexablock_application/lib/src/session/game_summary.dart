/// One card of the game selector (FR-01, FR-08, FR-19, FR-17).
///
/// A response model of primitives: the game, its name and the key of its
/// rules, whether it has levels, the figure of its best (read only where
/// [hasBest]), whether a saved game exists and whether it is the last one
/// played.
class GameSummary {
  /// A card with every value given.
  const GameSummary(
    String gameId,
    String nameKey,
    String rulesKey,
    bool hasLevels,
    bool hasBest,
    int headline,
    bool hasSavedGame,
    bool isLastPlayed, [
    String savedLevelId = '',
  ]) : _gameId = gameId,
       _nameKey = nameKey,
       _rulesKey = rulesKey,
       _hasLevels = hasLevels,
       _hasBest = hasBest,
       _headline = headline,
       _hasSavedGame = hasSavedGame,
       _isLastPlayed = isLastPlayed,
       _savedLevelId = savedLevelId;

  final String _gameId;
  final String _nameKey;
  final String _rulesKey;
  final bool _hasLevels;
  final bool _hasBest;
  final int _headline;
  final bool _hasSavedGame;
  final bool _isLastPlayed;
  final String _savedLevelId;

  /// The id of the game.
  String get gameId => _gameId;

  /// The key of its name in the texts of the app.
  String get nameKey => _nameKey;

  /// The key of its rules (How to play, FR-17).
  String get rulesKey => _rulesKey;

  /// Whether it is played by levels.
  bool get hasLevels => _hasLevels;

  /// Whether the player has a best result in it.
  bool get hasBest => _hasBest;

  /// The figure the card shows: the stars earned in a game with levels, the
  /// record score in one without; read only where [hasBest].
  int get headline => _headline;

  /// Whether a saved game exists.
  bool get hasSavedGame => _hasSavedGame;

  /// Whether it is the last game played (Continue, FR-19).
  bool get isLastPlayed => _isLastPlayed;

  /// The id of the saved level for level-based games, or empty otherwise.
  String get savedLevelId => _savedLevelId;
}
