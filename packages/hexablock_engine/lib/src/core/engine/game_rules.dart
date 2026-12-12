import '../board/board.dart';
import '../events/game_event.dart';
import 'game_end.dart';
import 'game_outcome.dart';

/// The answer of a validation: whether the move is accepted and, when it is
/// not, why (a translation key; empty when accepted) (C-19c, FR-41).
typedef Validation = ({bool accepted, String reason});

/// The settled state after a move and the variant events it produced, in
/// the order they happened (C-19c, C-06).
typedef Resolution<TState> = ({TState state, List<GameEvent> events});

/// The rules of one variant: the steps of the game cycle that vary (GoF
/// Strategy; C-19, C-19b, C-19c, C-06, C-20, NFR-01).
///
/// `GameEngine` delegates each step to it: which moves are valid, apply a
/// move, run the resolution rule, evaluate the end. Every variant scores in
/// [resolve], so the engine has no scoring step.
abstract interface class IGameRules<TCell, TMove, TState> {
  /// The board of [state].
  Board<TCell> boardOf(TState state);

  /// Whether [move] is valid in [state] and, if not, why.
  Validation validate(TState state, TMove move);

  /// The state after [move] is applied to [state].
  TState apply(TState state, TMove move);

  /// The settled state after the resolution rule, with the variant's events.
  Resolution<TState> resolve(TState state);

  /// The verdict on [state]: ongoing, won or lost.
  GameEnd evaluate(TState state);

  /// What a game in [state] measured.
  GameOutcome outcomeOf(TState state);
}
