import 'state_change.dart';

/// Receives each change of a game (GoF Observer: observer; C-06, FR-45,
/// FR-66).
///
/// The only listener interface of the engine (undo history, stopwatch, game
/// session). An output port too: the game session implements it in layer 2.
abstract interface class IStateListener<TState> {
  /// Hears [change].
  void onStateChanged(StateChange<TState> change);
}
