import 'session_view.dart';

/// One effect to animate and to sound: the event kind and the positions of
/// its cells (FR-09, C-20).
typedef Effect = ({String kind, List<List<int>> cells});

/// What a session sends after each change: the new view, one effect per
/// event, and the translation key of a rejected move (empty otherwise).
class SessionUpdate {
  /// Creates an update with [view], [effects] and [rejection].
  SessionUpdate(SessionView view, List<Effect> effects, String rejection)
    : _view = view,
      _effects = List.unmodifiable(effects),
      _rejection = rejection;

  final SessionView _view;
  final List<Effect> _effects;
  final String _rejection;

  /// The updated view of the game.
  SessionView get view => _view;

  /// Effects produced by the change, in order.
  List<Effect> get effects => _effects;

  /// Translation key of a rejected move, or empty when not rejected.
  String get rejection => _rejection;
}
