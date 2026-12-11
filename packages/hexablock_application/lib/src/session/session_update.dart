import 'notice.dart';
import 'session_view.dart';

/// One effect to animate and to sound: the event kind, the positions of its
/// cells and how many units it moved or removed (0 when it counts none;
/// FR-09, C-20).
typedef Effect = ({String kind, List<List<int>> cells, int amount});

/// What a session sends after each change: the new view, one effect per
/// event, the translation key of a rejected move (empty otherwise) and the
/// notice of the variant (an empty key otherwise).
class SessionUpdate {
  /// Creates an update with [view], [effects], [rejection] and [notice].
  SessionUpdate(
    SessionView view,
    List<Effect> effects,
    String rejection,
    Notice notice,
  ) : _view = view,
      _effects = List.unmodifiable(effects),
      _rejection = rejection,
      _notice = (key: notice.key, args: Map.unmodifiable(notice.args));

  final SessionView _view;
  final List<Effect> _effects;
  final String _rejection;
  final Notice _notice;

  /// The updated view of the game.
  SessionView get view => _view;

  /// Effects produced by the change, in order.
  List<Effect> get effects => _effects;

  /// Translation key of a rejected move, or empty when not rejected.
  String get rejection => _rejection;

  /// The notice of the variant for this change; its key is empty for none.
  Notice get notice => _notice;
}
