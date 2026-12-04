/// One level of the level selector (FR-02, LEVEL-1, LEVEL-2, P-1).
class LevelSummary {
  /// Creates a level summary.
  LevelSummary(
    String levelId,
    int number,
    int difficulty,
    bool unlocked,
    bool hasBest,
    Map<String, int> best,
  ) : _levelId = levelId,
      _number = number,
      _difficulty = difficulty,
      _unlocked = unlocked,
      _hasBest = hasBest,
      _best = Map.unmodifiable(best);

  final String _levelId;
  final int _number;
  final int _difficulty;
  final bool _unlocked;
  final bool _hasBest;
  final Map<String, int> _best;

  /// The stable id of the level.
  String get levelId => _levelId;

  /// The position of the level in its game, from 1.
  int get number => _number;

  /// The difficulty estimate, from 1 to 5.
  int get difficulty => _difficulty;

  /// Whether the player can play this level.
  bool get unlocked => _unlocked;

  /// Whether the player has a recorded best result for this level.
  bool get hasBest => _hasBest;

  /// The best result statistics; read only where [hasBest].
  Map<String, int> get best => _best;
}
