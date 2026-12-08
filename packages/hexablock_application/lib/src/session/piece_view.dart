/// A tray piece to draw (C-20): its slot, which the drop and rotate intents
/// send back, the positions of its cells and its palette key.
class PieceView {
  /// A piece with every value given.
  PieceView(int slot, List<List<int>> cells, String fill)
    : _slot = slot,
      _cells = List.unmodifiable([
        for (final c in cells) List<int>.unmodifiable(c),
      ]),
      _fill = fill;

  final int _slot;
  final List<List<int>> _cells;
  final String _fill;

  /// The tray slot.
  int get slot => _slot;

  /// The positions of its cells, relative to its origin.
  List<List<int>> get cells => _cells;

  /// Its palette key.
  String get fill => _fill;
}
