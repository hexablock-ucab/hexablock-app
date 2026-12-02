/// Raised by a constructor, named constructor or builder that refuses a
/// value (C-32, ADR-0010).
///
/// For a level, [check] names the failed check of the level format of
/// `hexablock-api` (`L1`, `F3`, `S2`, …), or `board.topology` when the
/// level names a topology that is not registered.
class InvalidValueError implements Exception {
  /// Creates the error; [check] is given only for a check of the level format.
  const InvalidValueError(this.message, [this.check]);

  /// What was refused and why.
  final String message;

  /// The failed check of the level format, if any.
  final String? check;

  @override
  String toString() => check == null
      ? 'InvalidValueError: $message'
      : 'InvalidValueError ($check): $message';
}
