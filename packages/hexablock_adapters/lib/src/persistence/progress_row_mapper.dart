import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'progress_dto.dart';

/// Maps between [ProgressRecord] of a [ProgressOwner] and [ProgressDto]
/// (ADR-0007, P-1).
class ProgressRowMapper {
  /// Creates the mapper.
  const ProgressRowMapper();

  /// Encodes [owner] and [record] as a database row DTO.
  ProgressDto toDto(ProgressOwner owner, ProgressRecord record) {
    final achievedAt = record.best.achievedAt;
    if (!achievedAt.isUtc) {
      throw InvalidValueError(
        'the result date $achievedAt is not in UTC',
        'result-utc',
      );
    }
    return ProgressDto(
      ownerId: ownerKey(owner),
      gameId: record.gameId,
      levelId: record.levelId,
      stats: jsonEncode(record.best.stats),
      achievedAt: achievedAt.toIso8601String(),
    );
  }

  /// Decodes a database row [dto] into a checked [ProgressRecord].
  ProgressRecord toRecord(ProgressDto dto) {
    final Object? decoded;
    try {
      decoded = jsonDecode(dto.stats);
    } on FormatException catch (e) {
      throw InvalidValueError(
        'progress stats are not valid JSON: ${e.message}',
        'progress-stats',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw InvalidValueError(
        'progress stats must be a JSON object',
        'progress-stats',
      );
    }
    final stats = <String, int>{};
    for (final entry in decoded.entries) {
      final value = entry.value;
      if (value is! int) {
        throw InvalidValueError(
          'progress stat "${entry.key}" must be an integer',
          'progress-stats',
        );
      }
      stats[entry.key] = value;
    }

    final DateTime achievedAt;
    try {
      achievedAt = DateTime.parse(dto.achievedAt);
    } on FormatException catch (e) {
      throw InvalidValueError(
        'progress achievedAt is invalid: ${e.message}',
        'result-utc',
      );
    }
    if (!achievedAt.isUtc) {
      throw InvalidValueError(
        'the result date $achievedAt is not in UTC',
        'result-utc',
      );
    }

    return (
      gameId: dto.gameId,
      levelId: dto.levelId,
      best: (stats: Map.unmodifiable(stats), achievedAt: achievedAt),
    );
  }

  /// Database key representing [owner] (empty string for guest).
  static String ownerKey(ProgressOwner owner) =>
      owner.isGuest ? '' : owner.userId;
}
