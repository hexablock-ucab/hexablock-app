import '../../session/level_summary.dart';

/// See the levels of a level-based game with their lock and best result
/// (FR-02, LEVEL-1, C-22).
abstract interface class IListLevelsUseCase {
  /// The levels of [gameId] in number order.
  Future<List<LevelSummary>> execute(String gameId);
}
