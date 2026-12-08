/// What every view model shares: listeners that a screen registers to
/// redraw when the view model changes (ADR-0007).
///
/// Plain Dart, so view models are tested without Flutter; the app's widgets
/// add a listener and rebuild.
abstract class ViewModel {
  final List<void Function()> _listeners = [];

  /// Calls [listener] after every change.
  void addListener(void Function() listener) => _listeners.add(listener);

  /// Stops calling [listener].
  void removeListener(void Function() listener) => _listeners.remove(listener);

  /// Tells every listener that the view model changed.
  void notifyListeners() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}
