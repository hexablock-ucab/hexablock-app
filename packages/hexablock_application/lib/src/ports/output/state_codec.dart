/// Output port: encodes a game state (including its piece source cursor) as
/// a saved-game payload and decodes it back (FR-16, C-22).
abstract interface class IStateCodec<TState> {
  /// Encodes [state] as an opaque non-empty string.
  String encode(TState state);

  /// Decodes [payload] back into a state.
  TState decode(String payload);
}
