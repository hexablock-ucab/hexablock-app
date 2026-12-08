import 'dart:convert';

import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/asset_reader.dart';
import '../../levels/json_fields.dart';

/// The Hexa Lines piece catalog, read from its configuration asset (FR-31,
/// LINES-5, LINES-7, NFR-01): a new shape is a new entry of the asset, not
/// new code.
///
/// The asset is `{"pieces": [{"color": "<TileColor>", "cells": [[q, r],
/// ...]}]}`; the random draws index the entries in this order. A saved game
/// keeps its tray, but after a catalog change its next draws come from the
/// new catalog.
class AssetLinesCatalog {
  /// A catalog read through [assets] from its path ([defaultPath] unless given), with shapes on [topology].
  AssetLinesCatalog(
    IAssetReader assets,
    ITopology topology, {
    this._path = defaultPath,
  }) : _assets = assets,
       _topology = topology;

  /// Where the app bundles the catalog.
  static const String defaultPath = 'assets/catalogs/hexa-lines.json';

  final IAssetReader _assets;
  final ITopology _topology;
  final String _path;

  /// The pieces of the catalog, in order; refuses an empty catalog (check
  /// `catalog-empty`), an unknown color (check `lines-piece-color`) and a
  /// shape outside 1 to 5 cells (check `lines-piece-size`, by [LinesPiece]).
  Future<List<LinesPiece>> load() async {
    final Object? decoded = jsonDecode(await _assets.readText(_path));
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('the Lines catalog must be a JSON object');
    }
    final entries = JsonFields(decoded).objects('pieces');
    if (entries.isEmpty) {
      throw InvalidValueError(
        'a Hexa Lines catalog needs at least one piece',
        'catalog-empty',
      );
    }
    return List.unmodifiable([for (final entry in entries) _pieceOf(entry)]);
  }

  LinesPiece _pieceOf(JsonFields entry) {
    final name = entry.string('color');
    final color = TileColor.values.where((c) => c.name == name);
    if (color.isEmpty) {
      throw InvalidValueError(
        'the Lines piece color "$name" is not a tile color',
        'lines-piece-color',
      );
    }
    final cells = {
      for (final numbers in entry.integerLists('cells')) Coordinate(numbers),
    };
    return LinesPiece(Shape(cells, _topology), color.single);
  }
}
