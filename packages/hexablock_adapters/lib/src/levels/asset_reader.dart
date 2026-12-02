/// Reads a bundled text asset (FR-04).
///
/// Declared in layer 3 and implemented by the Flutter app, so this package
/// does not import Flutter.
abstract interface class IAssetReader {
  /// The text of the asset at [path], such as
  /// `assets/levels/hexa-fit/hexa-fit-001.json`.
  Future<String> readText(String path);
}
