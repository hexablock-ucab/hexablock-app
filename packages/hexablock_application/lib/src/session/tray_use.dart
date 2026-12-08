/// How the player uses the tray of a variant, which the game screen obeys
/// without knowing the variant (C-20, NFR-01).
enum TrayUse {
  /// No tray: the player acts on the whole board (a swipe).
  none,

  /// The player picks a piece, then drops it on a cell or lifts a covered
  /// cell.
  pick,

  /// Like [pick], and a picked piece also turns (a second tap or the rotate
  /// button).
  pickAndRotate,

  /// The piece is given: a tap on a cell plays it, and the tray only shows
  /// it.
  given,
}
