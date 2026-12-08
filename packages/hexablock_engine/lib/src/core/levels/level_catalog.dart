import '../errors/invalid_value_error.dart';
import 'level_header.dart';

/// The levels of one game in number order (FR-02, FR-14, LEVEL-1).
///
/// It is the only place of the rule that the higher version of a level wins
/// when the bundled and the downloaded catalogs join (MD-12).
class LevelCatalog {
  /// Creates a catalog: one header per level id (check `catalog-duplicate`),
  /// every header of [gameId] (check `catalog-game`).
  LevelCatalog(String gameId, List<LevelHeader> headers)
    : _gameId = gameId,
      _headers = List<LevelHeader>.unmodifiable(
        <LevelHeader>[...headers]..sort((a, b) => a.number.compareTo(b.number)),
      ) {
    final ids = <String>{};
    for (final header in _headers) {
      if (header.gameId != gameId) {
        throw InvalidValueError(
          'level "${header.id}" is not of game "$gameId"',
          'catalog-game',
        );
      }
      if (!ids.add(header.id)) {
        throw InvalidValueError(
          'level "${header.id}" appears twice',
          'catalog-duplicate',
        );
      }
    }
  }

  final String _gameId;
  final List<LevelHeader> _headers;

  /// This catalog joined with [other] of the same game; per level, the
  /// higher version wins (LEVEL-1, FR-14). Another game is refused (check
  /// `catalog-game`).
  LevelCatalog mergedWith(LevelCatalog other) {
    if (other._gameId != _gameId) {
      throw InvalidValueError(
        'catalog of "${other._gameId}" cannot join "$_gameId"',
        'catalog-game',
      );
    }
    final byId = {for (final header in _headers) header.id: header};
    for (final header in other._headers) {
      final kept = byId[header.id];
      if (kept == null || header.isNewerThan(kept)) {
        byId[header.id] = header;
      }
    }
    return LevelCatalog(_gameId, byId.values.toList());
  }

  /// The levels in number order.
  List<LevelHeader> get inOrder => _headers;

  /// Whether the catalog holds the level [levelId].
  bool contains(String levelId) => _indexOf(levelId) >= 0;

  /// The header of [levelId]; only where [contains].
  LevelHeader headerOf(String levelId) {
    final index = _indexOf(levelId);
    if (index < 0) {
      throw StateError('the catalog holds no level "$levelId"');
    }
    return _headers[index];
  }

  /// Whether [levelId] is open: the first level, or the level right after a
  /// level in [completed] (LEVEL-1).
  bool isUnlocked(String levelId, Set<String> completed) {
    final index = _indexOf(levelId);
    if (index < 0) {
      return false;
    }
    return index == 0 || completed.contains(_headers[index - 1].id);
  }

  /// Whether a level follows [levelId] in number order.
  bool hasNextAfter(String levelId) {
    final index = _indexOf(levelId);
    return index >= 0 && index + 1 < _headers.length;
  }

  /// The level after [levelId]; only where [hasNextAfter].
  LevelHeader nextAfter(String levelId) {
    if (!hasNextAfter(levelId)) {
      throw StateError('no level follows "$levelId"');
    }
    return _headers[_indexOf(levelId) + 1];
  }

  int _indexOf(String levelId) =>
      _headers.indexWhere((header) => header.id == levelId);
}
