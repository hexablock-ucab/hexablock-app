import '../../core/board/board.dart';
import '../../core/capabilities/capability_set.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_factory.dart';
import '../../core/engine/game_rules.dart';
import '../../core/geometry/topology.dart';
import '../../core/memento/snapshot_history.dart';
import '../../core/pieces/piece_source.dart';
import '../../core/pieces/seeded_piece_source.dart';
import '../../core/progress/high_score_progress.dart';
import '../../core/progress/progress_model.dart';
import '../../core/progress/scoring_policy.dart';
import '../../core/random/random_source.dart';
import '../../core/rules/slide_merge_rule.dart';
import 'hexa_merge_rules.dart';
import 'merge_state.dart';
import 'number_tile.dart';
import 'tile_spawn.dart';
import 'tile_spawn_recipe.dart';

/// Creates the Hexa Merge family (GoF Abstract Factory: concrete factory;
/// GoF Builder: director; FR-60, FR-66, MERGE-4, NFR-01, NFR-05, C-20, C-21).
///
/// Builds a regular board of the configured radius through [BoardBuilder],
/// the rules with the scoring policy and slide rule it is given, the initial state
/// with a [SeededPieceSource] over [TileSpawnRecipe], a single-step
/// [SnapshotHistory] for undo without redo or timer (FR-66, MERGE-4), and
/// [HighScoreProgress].
class HexaMergeFactory
    implements IGameFactory<NumberTile, MergeMove, MergeState> {
  /// Creates the factory with [seed], [random], [topology], [radius], optional
  /// [target] tile (defaults to `2048`) and [fourPerHundred] spawn odds
  /// (defaults to `10`).
  HexaMergeFactory(
    int seed,
    IRandomSource random,
    ITopology topology,
    int radius,
    IScoringPolicy<MergeState> scoring,
    ISlideMergeRule<NumberTile> slideRule, {
    this._target,
    this._fourPerHundred = 10,
  }) : _seed = seed,
       _random = random,
       _topology = topology,
       _radius = radius,
       _scoring = scoring,
       _slideRule = slideRule;

  static const int _undoLimit = 1;

  final int _seed;
  final IRandomSource _random;
  final ITopology _topology;
  final int _radius;
  final IScoringPolicy<MergeState> _scoring;
  final ISlideMergeRule<NumberTile> _slideRule;
  final NumberTile? _target;
  final int _fourPerHundred;

  @override
  Board<NumberTile> createBoard() =>
      BoardBuilder<NumberTile>(_topology).regular(_radius).build();

  @override
  IGameRules<NumberTile, MergeMove, MergeState> createRules() =>
      HexaMergeRules(_scoring, _slideRule);

  @override
  MergeState createInitialState(Board<NumberTile> board) =>
      MergeState.start(board, _createPieceSource(), target: _target);

  @override
  CapabilitySet createCapabilities(
    GameEngine<NumberTile, MergeMove, MergeState> engine,
  ) {
    final history = SnapshotHistory<MergeState, MergeSnapshot>(
      engine,
      engine.state,
      _undoLimit,
    );
    engine.addListener(history);
    return CapabilitySet(
      undoable: history,
      redoable: null,
      timer: null,
      hidesBoardWhilePaused: false,
    );
  }

  @override
  IProgressModel createProgressModel() => const HighScoreProgress();

  IPieceSource<TileSpawn> _createPieceSource() => SeededPieceSource(
    _random.seeded(_seed),
    TileSpawnRecipe(_fourPerHundred),
  );
}
