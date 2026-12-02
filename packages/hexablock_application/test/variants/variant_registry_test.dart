import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/list_games_test_api.dart';

void main() {
  test('should_find_the_module_of_a_game_when_it_is_registered', () {
    final registry = VariantRegistry()..register(TestGame('game-a'));

    final module = registry.moduleFor('game-a');

    expect(module.rulesKey, 'rules.game-a');
    expect(() => registry.moduleFor('game-z'), throwsArgumentError);
  });

  test(
    'should_compare_preferences_by_their_values_when_two_are_built_alike',
    () {
      const first = Preferences.firstLaunch(
        language: Language.en,
        darkTheme: false,
      );

      final copy = first.copyWith(effectsOn: true);

      expect(copy, first);
      expect(copy.hashCode, first.hashCode);
      expect(first.copyWith(darkTheme: true), isNot(first));
    },
  );
}
