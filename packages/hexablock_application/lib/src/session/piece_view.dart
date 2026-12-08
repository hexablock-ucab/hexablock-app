/// A tray piece to draw (C-20): its slot, which the drop and rotate intents
/// send back, the positions of its cells, its palette key, whether it is
/// currently placed on the board, and whether it can rotate right now.
class PieceView {
  /// A piece with every value given.
  PieceView(
    int slot,
    List<List<int>> cells,
    String fill, [
    bool isPlaced = false,
    bool canRotate = false,
  ]) : _slot = slot,
       _cells = List.unmodifiable([
         for (final c in cells) List<int>.unmodifiable(c),
       ]),
       _fill = fill,
       _isPlaced = isPlaced,
       _canRotate = canRotate;

  final int _slot;
  final List<List<int>> _cells;
  final String _fill;
  final bool _isPlaced;
  final bool _canRotate;

  /// The tray slot.
  int get slot => _slot;

  /// The positions of its cells, relative to its origin.
  List<List<int>> get cells => _cells;

  /// Its palette key.
  String get fill => _fill;

  /// Whether this piece is currently placed on the board (attenuated in tray).
  bool get isPlaced => _isPlaced;

  /// Whether this piece can currently be rotated in the tray (FIT-2, FIT-7).
  bool get canRotate => _canRotate;
}
