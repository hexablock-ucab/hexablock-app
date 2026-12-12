import 'package:hexablock_application/hexablock_application.dart';

/// The presenter of a variant with levels: it gives the one that also tells
/// how the game goes against its level (C-20, FR-05, FR-44).
///
/// It lives in layer 3 because the modules of the variants are the only ones
/// that ask for it; layer 2 sees an [IVariantPresenter] and no level.
abstract interface class ILevelPresenter<TLevel, TMove, TState>
    implements IVariantPresenter<TMove, TState> {
  /// The presenter of a game of [level].
  IVariantPresenter<TMove, TState> forLevel(TLevel level);
}
