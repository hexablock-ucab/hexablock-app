/// The verdict of `IGameRules.evaluate` after each move (C-19c).
enum GameEnd {
  /// The game goes on.
  ongoing,

  /// The player won.
  won,

  /// The game is over without a win.
  lost,
}
