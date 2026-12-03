/// Why the engine notified (C-19c, FR-45, FR-66, FIT-5, FIT-6).
///
/// The history keeps a snapshot only on [moveApplied]; the stopwatch starts,
/// pauses and resumes on it.
enum ChangeCause {
  /// A move passed validation and was applied.
  moveApplied,

  /// Validation refused a move.
  moveRejected,

  /// Undo or redo replaced the state.
  restored,

  /// The game was paused.
  paused,

  /// The game was resumed.
  resumed,
}
