import '../../core/events/game_event.dart';
import '../../core/geometry/coordinate.dart';

/// One or more lines were cleared (FR-33, FR-09, C-06); the cells are the
/// cleared cells, line by line. The LineCleared event of assignment §3.3.
class LinesCleared extends GameEvent {
  /// The event of clearing [lines].
  LinesCleared(List<List<Coordinate>> lines)
    : super({for (final line in lines) ...line}.toList());

  @override
  String get kind => 'lines-cleared';
}
