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

      final fit = FitLevelMapper(topologies, const LevelMapper()).toLevel(
        await reader.readText('assets/levels/hexa-fit/hexa-fit-001.json'),
      );
      final sort = SortLevelMapper(topologies, const LevelMapper()).toLevel(
        await reader.readText('assets/levels/hexa-sort/hexa-sort-001.json'),
      );

      expect(
        [fit.header.id, sort.header.id],
        ['hexa-fit-001', 'hexa-sort-001'],
      );
    },
  );
}
