import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_view.dart';
import 'figure_shape.dart';
import 'piece_view.dart';
import 'result_summary.dart';
import 'tray_use.dart';

/// One figure of the HUD (spec §6.3): the translation key of its label, its
/// value as text, how it is drawn, the [total] of a goal, the [clockLimit]
/// (seconds) after which a stars figure loses one star (0 for none), and
/// the note under it as a translation key and its values (an empty key
/// for none).
typedef StatLine = ({
  String labelKey,
  String value,
  FigureShape shape,
  int total,
  int clockLimit,
  String noteKey,
  Map<String, Object> noteArgs,
});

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
    List<String> hintKeys, {
    this._offersUndo = false,
    this._offersRedo = false,
    this._summary,
    int? traySlots,
    this._isTimeRunning = false,
    this._streak = 0,
    this._levelNumber = 0,
  }) : _board = board,
       _tray = List.unmodifiable(tray),
       _stats = List.unmodifiable(stats),
       _phase = phase,
       _boardHidden = boardHidden,
       _canUndo = canUndo,
       _canRedo = canRedo,
       _elapsedSeconds = elapsedSeconds,
       _trayUse = trayUse,
       _hintKeys = List.unmodifiable(hintKeys),
       _traySlots = traySlots ?? tray.length;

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
  final bool _offersUndo;
  final bool _offersRedo;
  final ResultSummary? _summary;
  final int _traySlots;
  final bool _isTimeRunning;
  final int _streak;
  final int _levelNumber;

  /// The moves in a row that completed lines; 0 where there is no streak.
  int get streak => _streak;

  /// The number of the level being played; 0 in a game without levels.
  int get levelNumber => _levelNumber;

  /// The board.
  BoardView get board => _board;

  /// The pieces the player can place.
  List<PieceView> get tray => _tray;

  /// How many slots the tray has, the empty ones included, so a slot keeps
  /// its place when its piece leaves; the pieces of [tray] when not given.
  int get traySlots => _traySlots;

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

  /// Whether the game offers undo at all; the button shows, disabled while
  /// [canUndo] is false.
  bool get offersUndo => _offersUndo;

  /// Whether the game offers redo at all.
  bool get offersRedo => _offersRedo;

  /// What the result sheet says; null until the game is won or lost.
  ResultSummary? get summary => _summary;

  /// The seconds of a timed game.
  int get elapsedSeconds => _elapsedSeconds;

  /// Whether those seconds count now (FIT-5): the screen goes on counting
  /// between two views only while they do.
  bool get isTimeRunning => _isTimeRunning;

  /// How the player uses the tray, as the variant decides.
  TrayUse get trayUse => _trayUse;

  /// Translation keys of the hint shown under the board; empty for none.
  List<String> get hintKeys => _hintKeys;
}
