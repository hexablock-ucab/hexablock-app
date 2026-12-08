/// Reads the assets bundled with the app (FR-04, LINES-5).
///
/// Declared in layer 3 and implemented by the Flutter app, so this package
/// does not import Flutter.
abstract interface class IAssetReader {
  /// The text of the asset at [path], such as
  /// `assets/levels/hexa-fit/hexa-fit-001.json`.
  Future<String> readText(String path);

  /// The paths of the assets bundled directly in [folder] (ending in `/`),
  /// in no particular order; empty when the app bundles none there.
  Future<List<String>> pathsIn(String folder);
}
