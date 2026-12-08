import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_view.dart';
import 'piece_view.dart';
import 'tray_use.dart';

/// One statistic of the game screen: the translation key of its label and
/// its value as text.
typedef StatLine = ({String labelKey, String value});

/// Everything the game screen draws, the same for every variant (C-20,
/// C-22, FR-03, FIT-6). The screen only obeys.
class SessionView {
  /// A view with every value given.
  SessionView(
    BoardView board,
    List<PieceView> tray,
    List<StatLine> stats,
    PhaseKind phase,
    bool boardHidden,
    bool canUndo,
    bool canRedo,
    int elapsedSeconds,
    TrayUse trayUse,
    List<String> hintKeys,
  ) : _board = board,
      _tray = List.unmodifiable(tray),
      _stats = List.unmodifiable(stats),
      _phase = phase,
      _boardHidden = boardHidden,
      _canUndo = canUndo,
      _canRedo = canRedo,
      _elapsedSeconds = elapsedSeconds,
      _trayUse = trayUse,
      _hintKeys = List.unmodifiable(hintKeys);

  final BoardView _board;
  final List<PieceView> _tray;
  final List<StatLine> _stats;
  final PhaseKind _phase;
  final bool _boardHidden;
  final bool _canUndo;
  final bool _canRedo;
  final int _elapsedSeconds;
  final TrayUse _trayUse;
  final List<String> _hintKeys;

  /// The board.
  BoardView get board => _board;

  /// The pieces the player can place.
  List<PieceView> get tray => _tray;

  /// The statistics of the header.
  List<StatLine> get stats => _stats;

  /// Whether the game is playing, paused, won or lost.
  PhaseKind get phase => _phase;

  /// Whether the board is hidden while paused (FIT-6).
  bool get boardHidden => _boardHidden;

  /// Whether undo can run.
  bool get canUndo => _canUndo;

  /// Whether redo can run.
  bool get canRedo => _canRedo;

  /// The seconds of a timed game.
  int get elapsedSeconds => _elapsedSeconds;

  /// How the player uses the tray, as the variant decides.
  TrayUse get trayUse => _trayUse;

  /// Translation keys of the hint shown under the board; empty for none.
  List<String> get hintKeys => _hintKeys;
}
