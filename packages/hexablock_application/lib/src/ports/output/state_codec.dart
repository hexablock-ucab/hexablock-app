/// Output port: encodes a game state (including its piece source cursor) as
/// a saved-game payload and decodes it back (FR-16, C-22).
abstract interface class IStateCodec<TState> {
  /// Encodes [state] as an opaque non-empty string.
  String encode(TState state);

  /// Decodes [payload] back into a state; refuses a payload it cannot read,
  /// such as one of an older format, with an `InvalidValueError`, so the
  /// game can be discarded instead of failing.
  TState decode(String payload);
}
