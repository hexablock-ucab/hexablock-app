import 'dart:convert';

import 'package:hexablock_engine/hexablock_engine.dart';

import 'json_fields.dart';
import 'level_dto.dart';

/// Level document (JSON) to [LevelDto] to [LevelHeader] (FR-04, FR-14).
///
/// The variant level mappers start from [parse]. Fields the format does not
/// define are ignored: every level reaches the app already checked against
/// the JSON Schema by the API (task 0007, open question 2).
class LevelMapper {
  /// Creates the mapper.
  const LevelMapper();

  /// The fields of [document]; a broken document or a missing or mistyped
  /// common field raises a [FormatException] that names it.
  LevelDto parse(String document) {
    final Object? decoded = jsonDecode(document);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('a level document must be a JSON object');
    }
    final root = JsonFields(decoded);
    final board = root.object('board');
    return LevelDto(
      levelId: root.string('levelId'),
      gameId: root.string('gameId'),
      number: root.integer('number'),
      version: root.integer('version'),
      difficulty: root.integer('difficulty'),
      topology: board.string('topology'),
      board: board.json,
      payload: root.object('payload').json,
    );
  }

  /// The header of [dto]; the domain checks it (L1).
  LevelHeader toHeader(LevelDto dto) => LevelHeader(
    id: dto.levelId,
    gameId: dto.gameId,
    number: dto.number,
    version: dto.version,
    difficulty: dto.difficulty,
  );
}
