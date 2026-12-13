import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// A hand-written presenter of no variant: its view only has the hint that
/// [OtherLevelPresenter.new] makes of the level.
class OtherLevelPresenter<TLevel, TMove, TState>
    implements ILevelPresenter<TLevel, TMove, TState> {
  /// A presenter that shows what [tell] says of the level.
  OtherLevelPresenter(this._tell, [this._hint = '']);

  final String Function(TLevel level) _tell;
  final String _hint;

  @override
  List<List<List<int>>> rowsFilledBy(TState state, List<List<int>> cells) =>
      const [];

  @override
  IVariantPresenter<TMove, TState> forLevel(TLevel level) =>
      OtherLevelPresenter(_tell, _tell(level));

  @override
  bool understands(PlayerIntent intent) => false;

  @override
  TMove toMove(PlayerIntent intent, TState state) =>
      throw UnsupportedError('it understands no intent');

  @override
  SessionView present(TState state, PhaseKind phase) => SessionView(
    BoardView(const []),
    const [],
    const [],
    phase,
    false,
    false,
    false,
    0,
    TrayUse.none,
    [_hint],
  );

  @override
  Notice noticeOf(List<GameEvent> events, TState state) =>
      (key: '', args: const {});
}
