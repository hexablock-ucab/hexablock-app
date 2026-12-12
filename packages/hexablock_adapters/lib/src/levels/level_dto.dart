/// A level document in the level format of `hexablock-api`, parsed.
///
/// Primitives only; the variant part stays as decoded JSON for its mapper.
class LevelDto {
  /// Creates the DTO.
  const LevelDto({
    required this.levelId,
    required this.gameId,
    required this.number,
    required this.version,
    required this.difficulty,
    required this.topology,
    required this.board,
    required this.payload,
  });

  /// The stable id of the level, such as `hexa-fit-007`.
  final String levelId;

  /// The game the level belongs to.
  final String gameId;

  /// The position of the level in its game.
  final int number;

  /// The edit counter.
  final int version;

  /// The designer's estimate, from 1 to 5.
  final int difficulty;

  /// The topology `board.topology` names.
  final String topology;

  /// The `board` object.
  final Map<String, Object?> board;

  /// The `payload` object of the variant.
  final Map<String, Object?> payload;
}
