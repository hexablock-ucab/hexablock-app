import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/level_mother.dart';

void main() {
  test('should_keep_the_higher_version_of_each_level_in_number_order_when_two_catalogs_merge', () {
    final bundled = LevelMother.catalog({3: 1, 1: 1, 2: 1});
    final downloaded = LevelMother.catalog({4: 1, 2: 2, 1: 1});

    final merged = bundled.mergedWith(downloaded);

    expect(merged.inOrder.map((h) => h.id), [
      'hexa-fit-001',
      'hexa-fit-002',
      'hexa-fit-003',
      'hexa-fit-004',
    ]);
    expect(merged.inOrder.map((h) => h.version), [1, 2, 1, 1]);
  });

  test(
    'should_keep_the_newer_level_when_the_other_catalog_holds_an_older_version',
    () {
      final downloaded = LevelMother.catalog({1: 3});
      final bundled = LevelMother.catalog({1: 1});

      final merged = downloaded.mergedWith(bundled);

      expect(merged.headerOf('hexa-fit-001').version, 3);
    },
  );

  test('should_refuse_the_merge_with_check_catalog_game_when_the_other_catalog_is_of_another_game', () {
    final fit = LevelMother.catalog({1: 1});
    final sort = LevelMother.catalog({1: 1}, gameId: 'hexa-sort');

    void attempt() => fit.mergedWith(sort);

    expect(attempt, throwsCheck('catalog-game'));
  });

  test('should_refuse_the_catalog_with_check_catalog_game_when_a_header_is_of_another_game', () {
    void attempt() =>
        LevelMother.catalogOf([LevelMother.header(gameId: 'hexa-sort')]);

    expect(attempt, throwsCheck('catalog-game'));
  });

  test('should_refuse_the_catalog_with_check_catalog_duplicate_when_a_level_id_repeats', () {
    void attempt() => LevelMother.catalogOf([
      LevelMother.header(version: 1),
      LevelMother.header(version: 2),
    ]);

    expect(attempt, throwsCheck('catalog-duplicate'));
  });

  test('should_unlock_only_the_first_level_when_nothing_is_completed', () {
    final catalog = LevelMother.catalog({1: 1, 2: 1, 3: 1});

    final unlocked = catalog.inOrder.where((h) => catalog.isUnlocked(h.id, {}));

    expect(unlocked.map((h) => h.number), [1]);
  });

  test('should_unlock_the_next_level_when_the_one_before_is_completed', () {
    final catalog = LevelMother.catalog({1: 1, 2: 1, 3: 1});

    final unlocked = catalog.inOrder.where(
      (h) => catalog.isUnlocked(h.id, {'hexa-fit-002'}),
    );

    expect(unlocked.map((h) => h.number), [1, 3]);
    expect(catalog.isUnlocked('hexa-fit-009', {'hexa-fit-002'}), isFalse);
  });

  test('should_answer_the_next_level_when_one_follows', () {
    final catalog = LevelMother.catalog({1: 1, 2: 1});

    final next = catalog.nextAfter('hexa-fit-001');

    expect(next.id, 'hexa-fit-002');
    expect(catalog.hasNextAfter('hexa-fit-002'), isFalse);
    expect(catalog.hasNextAfter('hexa-fit-009'), isFalse);
    expect(catalog.contains('hexa-fit-002'), isTrue);
  });

  test('should_refuse_the_query_when_no_level_follows', () {
    final catalog = LevelMother.catalog({1: 1, 2: 1});

    void attempt() => catalog.nextAfter('hexa-fit-002');

    expect(attempt, throwsStateError);
  });

  test(
    'should_refuse_the_query_when_the_catalog_does_not_contain_the_level',
    () {
      final catalog = LevelMother.catalog({1: 1});

      void attempt() => catalog.headerOf('hexa-fit-002');

      expect(attempt, throwsStateError);
    },
  );
}
