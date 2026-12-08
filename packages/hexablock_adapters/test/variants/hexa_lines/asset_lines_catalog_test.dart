import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/disk_asset_reader.dart';

AssetLinesCatalog _catalogOf(String json) => AssetLinesCatalog(
  InMemoryAssetReader({AssetLinesCatalog.defaultPath: json}),
  HexTopology(),
);

void main() {
  test(
    'should_load_every_piece_with_its_color_when_the_bundled_catalog_is_read',
    () async {
      final catalog = AssetLinesCatalog(const DiskAssetReader(), HexTopology());

      final pieces = await catalog.load();

      expect(pieces, hasLength(18));
      expect(pieces.map((p) => p.size), [
        1, 2, 2, 2, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, //
      ]);
      expect(pieces.first.color, TileColor.red);
      expect(pieces.last.color, TileColor.yellow);
    },
  );

  test('should_add_a_piece_when_the_catalog_asset_gains_an_entry', () async {
    final catalog = _catalogOf(
      '{"pieces": [{"color": "cyan", "cells": [[0, 0], [1, 0], [2, 0]]}]}',
    );

    final pieces = await catalog.load();

    expect(pieces.single.cells, {
      Coordinate(const [0, 0]),
      Coordinate(const [1, 0]),
      Coordinate(const [2, 0]),
    });
  });

  test('should_refuse_the_catalog_when_a_piece_has_six_cells', () async {
    final catalog = _catalogOf(
      '{"pieces": [{"color": "red", "cells": '
      '[[0, 0], [1, 0], [2, 0], [3, 0], [4, 0], [5, 0]]}]}',
    );

    await expectLater(
      catalog.load(),
      throwsA(
        isA<InvalidValueError>().having(
          (e) => e.check,
          'check',
          'lines-piece-size',
        ),
      ),
    );
  });

  test('should_refuse_the_catalog_when_a_piece_has_an_unknown_color', () async {
    final catalog = _catalogOf(
      '{"pieces": [{"color": "pink", "cells": [[0, 0]]}]}',
    );

    await expectLater(
      catalog.load(),
      throwsA(
        isA<InvalidValueError>().having(
          (e) => e.check,
          'check',
          'lines-piece-color',
        ),
      ),
    );
  });

  test('should_refuse_the_catalog_when_it_has_no_piece', () async {
    final catalog = _catalogOf('{"pieces": []}');

    await expectLater(
      catalog.load(),
      throwsA(
        isA<InvalidValueError>().having(
          (e) => e.check,
          'check',
          'catalog-empty',
        ),
      ),
    );
  });
}
