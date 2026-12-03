import 'package:hexablock_engine/hexablock_engine.dart';

import '../../session/player_intent.dart';
import '../../session/session_view.dart';

/// Output port that one variant implements in layer 3 (C-20, C-22): it turns
/// a neutral intent into the variant's move and a state into the neutral
/// view of the game screen.
abstract interface class IVariantPresenter<TMove, TState> {
  /// Whether this variant has a move for [intent].
  bool understands(PlayerIntent intent);

  /// The move of [intent] on [state]; only where [understands].
  TMove toMove(PlayerIntent intent, TState state);

  /// The view of [state] in [phase].
  SessionView present(TState state, PhaseKind phase);
}
