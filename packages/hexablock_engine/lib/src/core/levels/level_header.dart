import '../errors/invalid_value_error.dart';

/// What every level shares, whatever its game (FR-04, FR-14, FR-23, LEVEL-1,
/// LEVEL-2).
///
/// [id] is `<gameId>-NNN`, with NNN the [number] on three digits, so a level
/// keeps its id across versions and the catalog can tell an update from a
/// new level.
class LevelHeader {
  /// Creates a header: [gameId] matches `^[a-z][a-z0-9-]{1,31}$` (check
  /// `level-game-id`); [number] >= 1 and [id] is `<gameId>-NNN` (check `L1`);
  /// [version] >= 1 (check `level-version`); [difficulty] in 1 .. 5 (check
  /// `level-difficulty`).
  LevelHeader({
    required String id,
    required String gameId,
    required int number,
    required int version,
    required int difficulty,
  }) : _id = id,
       _gameId = gameId,
       _number = number,
       _version = version,
       _difficulty = difficulty {
    if (!_gameIdPattern.hasMatch(gameId)) {
      throw InvalidValueError(
        'game id "$gameId" is not a valid game id',
        'level-game-id',
      );
    }
    if (number < 1) {
      throw InvalidValueError('level number $number is below 1', 'L1');
    }
    final expected = '$gameId-${number.toString().padLeft(3, '0')}';
    if (id != expected) {
      throw InvalidValueError('level id "$id" should be "$expected"', 'L1');
    }
    if (version < 1) {
      throw InvalidValueError('version $version is below 1', 'level-version');
    }
    if (difficulty < 1 || difficulty > 5) {
      throw InvalidValueError(
        'difficulty $difficulty is outside 1 .. 5',
        'level-difficulty',
      );
    }
  }

  static final RegExp _gameIdPattern = RegExp(r'^[a-z][a-z0-9-]{1,31}$');

  final String _id;
  final String _gameId;
  final int _number;
  final int _version;
  final int _difficulty;

  /// The stable id of the level, the same across versions.
  String get id => _id;

  /// The game the level belongs to.
  String get gameId => _gameId;

  /// The position of the level in its game, from 1.
  int get number => _number;

  /// The edit counter; a higher version replaces a lower one (FR-14).
  int get version => _version;

  /// The designer's estimate, from 1 to 5 (LEVEL-2).
  int get difficulty => _difficulty;

  /// Whether this is the same level as [other] in a higher version.
  bool isNewerThan(LevelHeader other) =>
      _id == other._id && _version > other._version;
}
