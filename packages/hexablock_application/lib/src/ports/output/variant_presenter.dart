import 'package:hexablock_engine/hexablock_engine.dart';

import '../../session/notice.dart';
import '../../session/player_intent.dart';
import '../../session/session_view.dart';

/// Output port that one variant implements in layer 3 (C-20, C-22): it turns
/// a neutral intent into the variant's move, a state into the neutral view
/// of the game screen, and its own events into a notice for the player.
abstract interface class IVariantPresenter<TMove, TState> {
  /// Whether this variant has a move for [intent].
  bool understands(PlayerIntent intent);

  /// The move of [intent] on [state]; only where [understands].
  TMove toMove(PlayerIntent intent, TState state);

  /// The view of [state] in [phase].
  SessionView present(TState state, PhaseKind phase);

  /// The notice that [events] of this variant earn on [state] (an empty
  /// key for none); only this variant knows its event kinds.
  Notice noticeOf(List<GameEvent> events, TState state);

  /// The rows that occupying [cells] would clear in [state], to show them
  /// while a piece is held; none where the variant clears no rows.
  List<List<List<int>>> rowsFilledBy(TState state, List<List<int>> cells);
}
