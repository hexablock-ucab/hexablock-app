import 'package:hexablock_engine/hexablock_engine.dart';

/// The effects a session reports, named once for what raises them and what
/// draws or sounds them.
enum EffectKind {
  /// A move was applied.
  moveApplied('move-applied'),

  /// A move was refused.
  moveRejected('move-rejected'),

  /// An undo or redo restored a state.
  stateRestored('state-restored'),

  /// The game was won.
  gameWon('game-won'),

  /// The game was lost.
  gameLost('game-lost'),

  /// Full lines were cleared.
  linesCleared(LinesCleared.kindName),

  /// The tiles slid across the board.
  tilesSlid(TilesSlid.kindName),

  /// The target tile appeared.
  targetReached(TargetReached.kindName),

  /// Tiles moved between stacks.
  stackTransferred(StackTransferred.kindName);

  const EffectKind(this.id);

  /// The text an effect carries as its kind.
  final String id;
}
