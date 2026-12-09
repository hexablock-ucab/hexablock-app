import 'level_document.dart';

/// The levels changed since a cursor and the new server UTC cursor returned by
/// `GET /levels?updatedAfter=...` (FR-14, FR-23, ADR-0009 §4).
typedef LevelPage = ({List<LevelDocument> levels, DateTime syncedAt});
