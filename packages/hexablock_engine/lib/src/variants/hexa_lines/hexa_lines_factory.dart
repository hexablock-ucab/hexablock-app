import '../../core/board/board.dart';
import '../../core/board/tile_color.dart';
import '../../core/capabilities/capability_set.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_factory.dart';
import '../../core/engine/game_rules.dart';
import '../../core/geometry/topology.dart';
import '../../core/pieces/piece_source.dart';
import '../../core/pieces/seeded_piece_source.dart';
import '../../core/progress/high_score_progress.dart';
import '../../core/progress/progress_model.dart';
import '../../core/progress/scoring_policy.dart';
import '../../core/random/random_source.dart';
import '../../core/rules/line_clear_rule.dart';
import 'catalog_recipe.dart';
import 'hexa_lines_rules.dart';
import 'lines_piece.dart';
import 'lines_state.dart';

/// Creates the Hexa Lines family (GoF Abstract Factory: concrete factory;
/// GoF Builder: director; FR-30, FR-31, FR-37, NFR-01, NFR-05, C-20).
///
/// Builds a regular board of the configured radius (`4`, FR-30) through
/// [BoardBuilder], the rules with the scoring policy and clearing rule it is
/// given,
/// the initial state with a [SeededPieceSource] over [CatalogRecipe], no
/// optional capabilities (FR-37), and [HighScoreProgress].
class HexaLinesFactory
    implements IGameFactory<TileColor, LinesMove, LinesState> {
  /// Creates the factory with [catalog], [seed], [random], [topology] and
  /// [radius].
  HexaLinesFactory(
    List<LinesPiece> catalog,
    int seed,
    IRandomSource random,
    ITopology topology,
    int radius,
    IScoringPolicy<LinesState> scoring,
    ILineClearRule<TileColor> clearRule,
  ) : _catalog = List.unmodifiable(catalog),
      _seed = seed,
      _random = random,
      _topology = topology,
      _radius = radius,
      _scoring = scoring,
      _clearRule = clearRule;

  final List<LinesPiece> _catalog;
  final int _seed;
  final IRandomSource _random;
  final ITopology _topology;
  final int _radius;
  final IScoringPolicy<LinesState> _scoring;
  final ILineClearRule<TileColor> _clearRule;

  @override
  Board<TileColor> createBoard() =>
      BoardBuilder<TileColor>(_topology).regular(_radius).build();

  @override
  IGameRules<TileColor, LinesMove, LinesState> createRules() =>
      HexaLinesRules(_scoring, _clearRule, _catalog);

  @override
  LinesState createInitialState(Board<TileColor> board) =>
      LinesState.start(board, _createPieceSource(), _catalog);

  @override
  CapabilitySet createCapabilities(
    GameEngine<TileColor, LinesMove, LinesState> engine,
  ) => CapabilitySet.none();

  @override
  IProgressModel createProgressModel() => const HighScoreProgress();

  IPieceSource<LinesPiece> _createPieceSource() =>
      SeededPieceSource(_random.seeded(_seed), CatalogRecipe(_catalog));
}
