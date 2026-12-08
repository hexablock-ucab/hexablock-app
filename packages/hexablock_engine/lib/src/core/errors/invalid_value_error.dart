/// Raised when a constructor, named constructor or builder refuses a value
/// (C-32, ADR-0010), so no object exists in an invalid state.
///
/// [check] names what was refused: a check of the level format (`L1`, …),
/// `board.topology` for a topology that is not registered, or the invariant
/// broken (`coordinate-empty`, `shape-disconnected`, `board-content`, …).
/// It is an [Exception], not an [Error]: a refused value from a level file
/// or a server is expected, and a caller may report it.
class InvalidValueError implements Exception {
  /// Creates the error with what was refused and the check that refused it.
  InvalidValueError(this._message, this._check);

  final String _message;
  final String _check;

  /// What was refused and why.
  String get message => _message;

  /// The name of the check that refused the value.
  String get check => _check;

  @override
  String toString() => 'InvalidValueError ($_check): $_message';
}
