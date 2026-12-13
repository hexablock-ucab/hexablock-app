/// Answers which rows occupying some cells would clear, without playing
/// (spec §7.1, FR-33).
abstract interface class IPreviewRowsUseCase {
  /// The rows, each as its cells, that [cells] would complete.
  List<List<List<int>>> execute(List<List<int>> cells);
}
