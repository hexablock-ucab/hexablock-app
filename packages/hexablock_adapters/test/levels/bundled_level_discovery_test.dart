import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:test/test.dart';

import '../support/disk_asset_reader.dart';

String _level(String gameId, int number) {
  final id = '$gameId-${number.toString().padLeft(3, '0')}';
  return '{"levelId": "$id", "gameId": "$gameId", "number": $number, '
      '"version": 1, "difficulty": 1, '
      '"board": {"topology": "hex"}, "payload": {}}';
}

void main() {
  late AppDatabase database;

  setUp(() => database = AppDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  test(
    'should_list_every_level_file_of_its_folder_when_a_game_is_new',
    () async {
      final repository = DriftLevelRepository(
        InMemoryAssetReader({
          'assets/levels/hexa-fill/hexa-fill-002.json': _level('hexa-fill', 2),
          'assets/levels/hexa-fill/hexa-fill-001.json': _level('hexa-fill', 1),
          'assets/levels/hexa-fill/README.md': 'not a level',
          'assets/levels/hexa-fit/hexa-fit-001.json': _level('hexa-fit', 1),
        }),
        database,
        const LevelMapper(),
      );

      final catalog = await repository.bundled('hexa-fill');

      expect(catalog.inOrder.map((h) => h.id), [
        'hexa-fill-001',
        'hexa-fill-002',
      ]);
    },
  );

  test('should_find_a_sixteenth_level_when_it_is_added_to_the_assets', () async {
    final files = {
      for (var n = 1; n <= 16; n++)
        'assets/levels/hexa-fit/hexa-fit-${n.toString().padLeft(3, '0')}.json':
            _level('hexa-fit', n),
    };
    final repository = DriftLevelRepository(
      InMemoryAssetReader(files),
      database,
      const LevelMapper(),
    );

    final catalog = await repository.bundled('hexa-fit');

    expect(catalog.inOrder.last.id, 'hexa-fit-016');
  });

  test('should_have_no_bundled_level_when_a_game_has_no_folder', () async {
    final repository = DriftLevelRepository(
      const DiskAssetReader(),
      database,
      const LevelMapper(),
    );

    final catalog = await repository.bundled('hexa-lines');

    expect(catalog.inOrder, isEmpty);
  });
}
