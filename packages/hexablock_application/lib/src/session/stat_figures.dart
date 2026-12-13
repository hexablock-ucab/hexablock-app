/// The figures of a result that the screens and use cases show, read from its
/// statistics (FR-04, FR-05, P-1).
///
/// The only names of statistics the generic code knows are here; a figure the
/// result does not measure is 0.
extension StatFigures on Map<String, int> {
  /// The stars earned.
  int get stars => this['stars'] ?? 0;

  /// The moves used.
  int get moves => this['moves'] ?? 0;

  /// The points scored.
  int get score => this['score'] ?? 0;

  /// The seconds played.
  int get seconds => this['seconds'] ?? 0;
}
