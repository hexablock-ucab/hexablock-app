/// The points one move earns, read from the state after the move (GoF
/// Strategy; C-06, C-19e, FR-05, LINES-3, SCORE-1, SCORE-2).
///
/// Each state keeps what its last move did, and the rules call the policy.
/// A different scoring policy is one new class and one changed line in the
/// variant's factory (NFR-01).
abstract interface class IScoringPolicy<TState> {
  /// The points the move that led to [after] earns.
  int pointsFor(TState after);
}
