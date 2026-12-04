import 'package:hexablock_engine/hexablock_engine.dart';

/// The answer of one move, for the game screen (FR-06, FR-08, C-22, P-1).
class MoveResult {
  /// Creates the result of a move.
  MoveResult(
    GameEnd end,
    Map<String, int> stats,
    bool isNewBest,
    String nextLevelId,
  ) : _end = end,
      _stats = Map.unmodifiable(stats),
      _isNewBest = isNewBest,
      _nextLevelId = nextLevelId;

  /// A move after which the game continues.
  MoveResult.ongoing() : this(GameEnd.ongoing, const {}, false, '');

  final GameEnd _end;
  final Map<String, int> _stats;
  final bool _isNewBest;
  final String _nextLevelId;

  /// Whether the game ended with this move.
  bool get isOver => _end != GameEnd.ongoing;

  /// How the game ended (or [GameEnd.ongoing]).
  GameEnd get end => _end;

  /// The statistics of the finished game, keyed by name (P-1).
  Map<String, int> get stats => _stats;

  /// Whether the result beat the player's previous best.
  bool get isNewBest => _isNewBest;

  /// Whether a next level follows the completed one (FR-06).
  bool get hasNextLevel => _nextLevelId.isNotEmpty;

  /// The id of the next level, or empty when [hasNextLevel] is false.
  String get nextLevelId => _nextLevelId;
}
