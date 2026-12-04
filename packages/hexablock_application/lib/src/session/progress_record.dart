import 'package:hexablock_engine/hexablock_engine.dart';

/// The best result of a game (empty `levelId`) or of one of its levels, for
/// one owner (FR-08, FR-12, FR-21, ADR-0009).
typedef ProgressRecord = ({String gameId, String levelId, GameResult best});
