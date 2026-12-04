import 'package:hexablock_engine/hexablock_engine.dart';

/// A listener that keeps every change it hears (AGENTS.md §5).
///
/// What the engine notified is the observable result of the Observer, so
/// the tests assert these changes.
class RecordingListener<TState> implements IStateListener<TState> {
  final List<StateChange<TState>> _changes = [];

  /// The changes heard, oldest first.
  List<StateChange<TState>> get changes => List.unmodifiable(_changes);

  @override
  void onStateChanged(StateChange<TState> change) {
    _changes.add(change);
  }
}
