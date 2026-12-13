import 'package:test/test.dart';

import '../support/game_mother.dart';

void main() {
  test('should_offer_undo_and_redo_when_the_game_has_a_redoable_history', () {
    final capabilities = GameMother.capabilities(undo: true, redo: true);

    final offered = [capabilities.offersUndo, capabilities.offersRedo];

    expect(offered, [true, true]);
  });

  test('should_offer_undo_without_redo_when_the_game_only_undoes', () {
    final capabilities = GameMother.capabilities(undo: true);

    final offered = [capabilities.offersUndo, capabilities.offersRedo];

    expect(offered, [true, false]);
  });

  test('should_offer_neither_when_the_game_has_no_history', () {
    final capabilities = GameMother.noCapabilities();

    final offered = [capabilities.offersUndo, capabilities.offersRedo];

    expect(offered, [false, false]);
  });
}
