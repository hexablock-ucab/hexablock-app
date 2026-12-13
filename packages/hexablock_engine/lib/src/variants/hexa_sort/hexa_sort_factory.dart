import '../../core/board/board.dart';
import '../../core/capabilities/capability_set.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_factory.dart';
import '../../core/engine/game_rules.dart';
import '../../core/progress/progress_model.dart';
import '../../core/progress/scoring_policy.dart';
import '../../core/random/random_source.dart';
import 'cascade_transfer_rule.dart';
import 'color_stack.dart';
import 'hexa_sort_rules.dart';
import 'sort_level.dart';
import 'sort_level_progress.dart';
import 'sort_state.dart';

/// Creates the Hexa Sort family from one level (FR-50, FR-51, FR-56, SORT-6,
/// NFR-05).
///
/// The level's empty board, the rules with the cascade and the scoring
/// policy it is given (NFR-01), the first state with the level's tray (seeded with the level's
/// own seed, SORT-6), no capabilities (no undo, FR-56) and the progress of
/// the level.
class HexaSortFactory implements IGameFactory<ColorStack, SortMove, SortState> {
  /// The factory of [level]; [random] is seeded with the level's seed.
  HexaSortFactory(
    SortLevel level,
    IRandomSource random,
    IScoringPolicy<SortState> scoring,
    ICascadeRule cascade,
  ) : _level = level,
      _random = random,
      _scoring = scoring,
      _cascade = cascade;

  final SortLevel _level;
  final IRandomSource _random;
  final IScoringPolicy<SortState> _scoring;
  final ICascadeRule _cascade;

  @override
  Board<ColorStack> createBoard() => _level.emptyBoard();

  @override
  IGameRules<ColorStack, SortMove, SortState> createRules() =>
      HexaSortRules(_level, _cascade, _scoring);

  @override
  SortState createInitialState(Board<ColorStack> board) =>
      SortState.start(board, _level.trayFrom(_random));

  @override
  CapabilitySet createCapabilities(
    GameEngine<ColorStack, SortMove, SortState> engine,
  ) => CapabilitySet.none();

  @override
  IProgressModel createProgressModel() => SortLevelProgress(_level);
}
