import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

void main() {
  test('should_have_seen_no_how_to_play_when_the_app_launches_first', () {
    final preferences = Preferences.firstLaunch('es');

    final seen = preferences.hasSeenHowTo('hexa-fit');

    expect(seen, isFalse);
  });

  test(
    'should_vibrate_until_the_player_turns_it_off_when_the_app_launches',
    () {
      final before = Preferences.firstLaunch('es').withHowToSeen('hexa-fit');

      final after = before.withHaptics(false);

      expect(before.hapticsOn, isTrue);
      expect(after.hapticsOn, isFalse);
      expect(after.hasSeenHowTo('hexa-fit'), isTrue);
      expect(after, isNot(before));
    },
  );

  test('should_mark_only_that_game_when_its_how_to_play_was_seen', () {
    final before = Preferences.firstLaunch('en').withTileSymbols(true);

    final after = before.withHowToSeen('hexa-fit');

    expect(after.hasSeenHowTo('hexa-fit'), isTrue);
    expect(after.hasSeenHowTo('hexa-sort'), isFalse);
    expect(after.howToSeen, {'hexa-fit'});
    expect(after.language, Language.en);
    expect(after.tileSymbols, isTrue);
    expect(after, isNot(before));
  });

  test('should_keep_the_seen_games_when_another_value_changes', () {
    final before = Preferences.firstLaunch('es').withHowToSeen('hexa-sort');

    final after = before
        .withMusic(false)
        .withEffects(false)
        .withLanguage(Language.en)
        .withTheme(ThemeChoice.dark)
        .withTileSymbols(true);

    expect(after.hasSeenHowTo('hexa-sort'), isTrue);
    expect(
      after,
      const Preferences(false, false, Language.en, ThemeChoice.dark, true, {
        'hexa-sort',
      }),
    );
    expect(after.hashCode, after.withHowToSeen('hexa-sort').hashCode);
  });
}
