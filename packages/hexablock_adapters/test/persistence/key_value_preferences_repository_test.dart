import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/settings_test_api.dart';

void main() {
  test('should_hold_no_preferences_when_nothing_was_stored', () async {
    final repository = KeyValuePreferencesRepository(InMemoryKeyValueStore());

    final stored = await repository.hasStored();

    expect(stored, isFalse);
  });

  test(
    'should_read_back_every_value_when_the_preferences_are_stored',
    () async {
      final repository = KeyValuePreferencesRepository(InMemoryKeyValueStore());
      const saved = Preferences(
        false,
        true,
        Language.en,
        ThemeChoice.light,
        true,
        {},
        false,
      );

      await repository.save(saved);

      expect(await repository.hasStored(), isTrue);
      expect(await repository.load(), saved);
    },
  );

  test('should_fall_back_to_the_first_launch_values_when_a_stored_value_is_unknown', () async {
    final store = InMemoryKeyValueStore();
    await store.write('preferences.language', 'fr');
    await store.write('preferences.theme', 'sepia');
    final repository = KeyValuePreferencesRepository(store);

    final loaded = await repository.load();

    expect(loaded, Preferences.firstLaunch('es'));
  });

  test('should_read_back_the_games_whose_how_to_play_was_seen_when_they_are_stored', () async {
    final repository = KeyValuePreferencesRepository(InMemoryKeyValueStore());
    final saved = Preferences.firstLaunch('es')
        .withHowToSeen('hexa-sort')
        .withHowToSeen('hexa-fit');

    await repository.save(saved);

    expect(await repository.load(), saved);
  });
}
