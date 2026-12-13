import '../ports/input/preview_rows_use_case.dart';
import '../services/session_manager.dart';

/// Asks the active game for the rows a held piece would clear.
class PreviewRowsUseCase implements IPreviewRowsUseCase {
  /// Creates the use case over [sessions].
  PreviewRowsUseCase(SessionManager sessions) : _sessions = sessions;

  final SessionManager _sessions;

  @override
  List<List<List<int>>> execute(List<List<int>> cells) =>
      _sessions.hasActive ? _sessions.active.rowsFilledBy(cells) : const [];
}
