/// Something whose current state can be replaced by a restored one
/// (FR-45, FR-66, C-21).
///
/// The undo history needs only this of the engine (ISP).
abstract interface class IRestorable<TState> {
  /// Replaces the current state with [state].
  void restore(TState state);
}
