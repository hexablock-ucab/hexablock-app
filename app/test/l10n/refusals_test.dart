import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/l10n/app_strings.dart';
import 'package:hexablock_application/hexablock_application.dart';

// The reasons the rules of the games give for refusing a move (C-19c), which
// the notice over the board shows.
const _refusals = [
  'hexa-fit-cannot-place',
  'hexa-fit-not-placed',
  'hexa-fit-rotate-off-board',
  'hexa-lines-does-not-fit',
  'hexa-merge-nothing-moves',
  'hexa-sort-cell-taken',
  'hexa-sort-slot-empty',
];

void main() {
  test('should_say_why_in_words_when_a_game_refuses_a_move', () {
    final texts = [
      for (final language in Language.values)
        for (final refusal in _refusals) AppStrings(language).text(refusal),
    ];

    final untranslated = texts.where(_refusals.contains);

    expect(untranslated, isEmpty);
  });
}
