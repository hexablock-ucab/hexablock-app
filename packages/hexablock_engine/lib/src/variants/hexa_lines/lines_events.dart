import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';

/// One or more lines were cleared (FR-33, FR-09, C-06); the cells are the
/// cleared cells, line by line, and its amount the number of lines. The
/// LineCleared event of assignment §3.3.
class LinesCleared extends GameEvent {
  /// The event of clearing [lines].
  LinesCleared(List<List<Coordinate>> lines)
    : super({for (final line in lines) ...line}.toList(), amount: lines.length);

  @override
  String get kind => kindName;

  /// The [kind] of every event of this class.
  static const String kindName = 'lines-cleared';
}
