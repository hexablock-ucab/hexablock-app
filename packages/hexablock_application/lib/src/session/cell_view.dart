/// One cell to draw (C-20, C-31, FR-18): its position (the numbers of its
/// `Coordinate`), its fills bottom to top as palette keys, a label (empty
/// when the cell shows none) and marks.
class CellView {
  /// A cell with every value given.
  CellView(
    List<int> position,
    List<String> fills,
    String label,
    List<String> marks,
  ) : _position = List.unmodifiable(position),
      _fills = List.unmodifiable(fills),
      _label = label,
      _marks = List.unmodifiable(marks);

  final List<int> _position;
  final List<String> _fills;
  final String _label;
  final List<String> _marks;

  /// The numbers of its position, read by the renderer of its topology.
  List<int> get position => _position;

  /// Its fills, bottom to top, as palette keys; empty for an empty cell.
  List<String> get fills => _fills;

  /// The text on top; empty when the cell shows none.
  String get label => _label;

  /// Keys of what a variant shows on a cell besides its content.
  List<String> get marks => _marks;
}
