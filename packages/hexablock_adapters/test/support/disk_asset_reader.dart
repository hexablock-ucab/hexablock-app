import 'dart:io';

import 'package:hexablock_adapters/hexablock_adapters.dart';

/// Reads the app's bundled assets from disk, below [root], as the Flutter
/// asset bundle would (paths with forward slashes, relative to `app/`).
class DiskAssetReader implements IAssetReader {
  /// A reader of the files below [root].
  const DiskAssetReader([this.root = '../../app']);

  /// The folder the asset paths start from.
  final String root;

  @override
  Future<String> readText(String path) => File('$root/$path').readAsString();

  @override
  Future<List<String>> pathsIn(String folder) async {
    final directory = Directory('$root/$folder');
    if (!directory.existsSync()) {
      return const [];
    }
    return [
      for (final file in directory.listSync().whereType<File>())
        '$folder${file.uri.pathSegments.last}',
    ];
  }
}

/// Assets held in memory, by path, for the cases the bundle does not ship.
class InMemoryAssetReader implements IAssetReader {
  /// A reader of [files], keyed by asset path.
  const InMemoryAssetReader(this.files);

  /// The text of each asset, by path.
  final Map<String, String> files;

  @override
  Future<String> readText(String path) async =>
      files[path] ?? (throw StateError('no asset $path'));

  @override
  Future<List<String>> pathsIn(String folder) async => [
    for (final path in files.keys)
      if (path.startsWith(folder)) path,
  ];
}
