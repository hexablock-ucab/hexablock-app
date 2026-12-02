import '../errors/invalid_value_error.dart';

/// What every level shares, whatever its game (LEVEL-1, LEVEL-2).
///
/// [id] is `<gameId>-NNN`, with NNN the [number] on three digits (check L1).
class LevelHeader {
  /// Creates a header and checks its invariant.
  LevelHeader({
    required this.id,
    required this.gameId,
    required this.number,
    required this.version,
    required this.difficulty,
  }) {
    if (!_gameIdPattern.hasMatch(gameId)) {
      throw InvalidValueError('game id "$gameId" is not a valid game id');
    }
    if (number < 1) {
      throw InvalidValueError('level number $number is below 1', 'L1');
    }
    final expected = '$gameId-${number.toString().padLeft(3, '0')}';
    if (id != expected) {
      throw InvalidValueError('level id "$id" should be "$expected"', 'L1');
    }
    if (version < 1) {
      throw InvalidValueError('version $version is below 1');
    }
    if (difficulty < 1 || difficulty > 5) {
      throw InvalidValueError('difficulty $difficulty is outside 1 to 5');
    }
  }

  static final RegExp _gameIdPattern = RegExp(r'^[a-z][a-z0-9-]{1,31}$');

  /// The stable id of the level, the same across versions.
  final String id;

  /// The game the level belongs to.
  final String gameId;

  /// The position of the level in its game, from 1.
  final int number;

  /// The edit counter; a higher version replaces a lower one.
  final int version;

  /// The designer's estimate, from 1 to 5.
  final int difficulty;

  /// Whether this is the same level as [other] in a higher version.
  bool isNewerThan(LevelHeader other) =>
      id == other.id && version > other.version;
}
