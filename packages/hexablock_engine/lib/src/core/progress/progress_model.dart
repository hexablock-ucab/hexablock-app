import '../engine/game_outcome.dart';

/// The result of one game as it is saved, synced and ranked: the statistics
/// its progress model keeps, keyed by name (P-1), and when it was reached,
/// in UTC (FR-08, FR-12, RANK-1, RANK-2).
typedef GameResult = ({Map<String, int> stats, DateTime achievedAt});

/// How a game turns its outcome into a result and compares two results
/// (GoF Strategy; C-19e, C-06, FR-08, FR-36, FR-67, RANK-1).
abstract interface class IProgressModel {
  /// Whether [outcome] earns a result (a lost level does not).
  bool earnsResult(GameOutcome outcome);

  /// The result of [outcome] reached [at]; only when [earnsResult].
  GameResult resultOf(GameOutcome outcome, DateTime at);

  /// Whether [candidate] is better than [best] (the RANK-1 order).
  bool isBetter(GameResult candidate, GameResult best);
}
