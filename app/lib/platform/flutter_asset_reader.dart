import 'package:flutter/services.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';

/// Reads bundled assets with Flutter's root bundle (FR-04).
class FlutterAssetReader implements IAssetReader {
  /// Creates the reader.
  const FlutterAssetReader();

  @override
  Future<String> readText(String path) => rootBundle.loadString(path);
}
