import 'progress_record.dart';

/// What the server answered to a progress sync: whether it accepted the
/// session and, when authorized, the merged progress of the game (FR-12,
/// FR-21, ADR-0009).
typedef SyncAnswer = ({bool authorized, List<ProgressRecord> merged});
