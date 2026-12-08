import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_app/platform/flutter_asset_reader.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'should_build_the_first_level_of_each_game_when_its_asset_is_read',
    () async {
      final topologies = TopologyRegistry()..register(HexTopology());
      const reader = FlutterAssetReader();

      final fitText = await reader.readText(
        'assets/levels/hexa-fit/hexa-fit-001.json',
      );
      final sortText = await reader.readText(
        'assets/levels/hexa-sort/hexa-sort-001.json',
      );

      final fit = FitLevelMapper(
        topologies,
        const LevelMapper(),
      ).toLevel(fitText);
      final sort = SortLevelMapper(
        topologies,
        const LevelMapper(),
      ).toLevel(sortText);

      expect(const LevelMapper().parse(fitText).levelId, 'hexa-fit-001');
      expect(const LevelMapper().parse(sortText).levelId, 'hexa-sort-001');
      expect(fit.emptyBoard().coordinates, isNotEmpty);
      expect(sort.emptyBoard().coordinates, hasLength(19));
    },
  );

  test(
    'should_list_every_bundled_level_when_the_level_folder_is_read',
    () async {
      const reader = FlutterAssetReader();

      final paths = await reader.pathsIn('assets/levels/hexa-fit/');

      expect(paths, hasLength(15));
      expect(paths, contains('assets/levels/hexa-fit/hexa-fit-015.json'));
    },
  );

  test(
    'should_load_the_lines_catalog_when_the_bundled_asset_is_read',
    () async {
      final catalog = AssetLinesCatalog(
        const FlutterAssetReader(),
        HexTopology(),
      );

      final pieces = await catalog.load();

      expect(pieces, hasLength(18));
    },
  );
}
