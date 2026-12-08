import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_app/platform/flutter_asset_reader.dart';

/// The bundled assets of the app, with the level files of [levels] in place
/// of the bundled levels of their folder.
///
/// A folder that holds a test level lists only the test levels; every other
/// path is read from the real bundle.
class TestLevelAssetReader implements IAssetReader {
  /// A reader that shows [levels], keyed by asset path, over the bundle.
  const TestLevelAssetReader(this.levels);

  /// The text of each test level, by asset path.
  final Map<String, String> levels;

  static const IAssetReader _bundle = FlutterAssetReader();

  @override
  Future<String> readText(String path) async =>
      levels[path] ?? await _bundle.readText(path);

  @override
  Future<List<String>> pathsIn(String folder) async {
    final own = [
      for (final path in levels.keys)
        if (path.startsWith(folder) &&
            !path.substring(folder.length).contains('/'))
          path,
    ];
    return own.isNotEmpty ? own : _bundle.pathsIn(folder);
  }
}
