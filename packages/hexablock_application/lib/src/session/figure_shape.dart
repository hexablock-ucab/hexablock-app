/// How the game screen draws one figure of the HUD (spec §6.3, C-20): the
/// presenter of each variant picks it, so the screen never asks which game
/// it shows.
enum FigureShape {
  /// The value as text, with an optional note under it.
  plain,

  /// The points of the game, which count up to their new value.
  score,

  /// The value out of a total, with one segment per block of the goal.
  goal,

  /// Three stars: the value says how many are still in play; one more is
  /// lost once the clock passes the figure's clock limit.
  stars,

  /// The time played as m:ss, counted by the screen while the game runs.
  clock,

  /// The best score: the higher of the stored best and the value.
  best,
}
