/// Optional capability: the game measures its time, in whole seconds (C-21,
/// FR-44, FIT-5).
abstract interface class ITimed {
  /// The time played, in whole seconds, truncated.
  int get elapsedSeconds;

  /// Whether the time counts now: not before the first move, while paused or
  /// once the game is over.
  bool get isRunning;
}
