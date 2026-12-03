import '../board/board.dart';
import '../capabilities/capability_set.dart';
import '../progress/progress_model.dart';
import 'game_engine.dart';
import 'game_rules.dart';

/// Creates the family of one variant: board, rules (with their scoring
/// policy), initial state (with its piece source), capabilities and progress
/// model (GoF Abstract Factory; assignment §3.3; C-06, C-19, C-20, C-21).
///
/// One instance per game, configured through its constructor (level, seed,
/// random source prototype, topology, radius).
abstract interface class IGameFactory<TCell, TMove, TState> {
  /// The empty board of the game.
  Board<TCell> createBoard();

  /// The rules of the variant.
  IGameRules<TCell, TMove, TState> createRules();

  /// The state a new game starts with on [board].
  TState createInitialState(Board<TCell> board);

  /// The capabilities of the game, registered as listeners of [engine].
  CapabilitySet createCapabilities(GameEngine<TCell, TMove, TState> engine);

  /// How the game turns its outcome into a result.
  IProgressModel createProgressModel();
}
