/// The server refused these entries of an upload for good; sending them again
/// cannot succeed (FR-21, ADR-0009 §3).
class ProgressRejected implements Exception {
  /// The refusal of the entries of [levelIds], never empty.
  ProgressRejected(Set<String> levelIds)
    : _levelIds = Set.unmodifiable(levelIds);

  final Set<String> _levelIds;

  /// The levels of the refused entries.
  Set<String> get levelIds => _levelIds;

  @override
  String toString() => 'ProgressRejected($_levelIds)';
}
