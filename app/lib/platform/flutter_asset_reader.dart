import 'package:flutter/services.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';

/// Reads bundled assets with Flutter's root bundle and lists them with its
/// asset manifest (FR-04, LINES-5).
class FlutterAssetReader implements IAssetReader {
  /// Creates the reader.
  const FlutterAssetReader();

  @override
  Future<String> readText(String path) => rootBundle.loadString(path);

  /// The manifest lists every asset the build bundled, so a file added to a
  /// folder declared in `pubspec.yaml` is found without a code change.
  @override
  Future<List<String>> pathsIn(String folder) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return [
      for (final path in manifest.listAssets())
        if (path.startsWith(folder) &&
            !path.substring(folder.length).contains('/'))
          path,
    ];
  }
}
