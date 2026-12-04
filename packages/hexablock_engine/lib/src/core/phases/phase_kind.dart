/// The name of a phase, for events, views and tests (C-19c).
enum PhaseKind {
  /// The game accepts moves.
  playing,

  /// The game is paused.
  paused,

  /// The player won.
  won,

  /// The game is over without a win.
  lost,
}
