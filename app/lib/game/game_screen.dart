import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/onix/onix_background.dart';
import '../common/onix/onix_sheet.dart';
import '../common/onix/onix_toast.dart';
import '../common/onix/sync_icon.dart';
import '../common/pause_menu.dart';
import '../l10n/app_strings.dart';
import '../rendering/board_palette.dart';
import '../rendering/board_renderer.dart';
import '../rendering/onix/onix_colors.dart';
import '../screen_keys.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';
import 'dragged_piece.dart';
import 'fit_motion.dart';
import 'game_hud.dart';
import 'line_clear.dart';
import 'merge_slide.dart';
import 'result_sheet.dart';
import 'stack_cascade.dart';

/// The unified game screen for every registered variant (FR-03 to FR-08,
/// FR-16, FR-17, FR-32, FR-41, FR-42, FIT-8, C-20, C-22).
///
/// It renders the neutral [SessionView], turns drag-and-drop gestures,
/// accessible taps, per-piece rotations and 6-direction swipes into
/// [PlayerIntent]s, asks the engine through [GameViewModel] whether a dragged
/// piece fits, and never branches on a variant type.
class GameScreen extends StatefulWidget {
  /// Creates the game screen backed by [viewModel].
  const GameScreen({
    required this.viewModel,
    required this.renderer,
    required this.topology,
    required this.gameId,
    required this.nameKey,
    required this.settings,
    this.levelId = '',
    this.levelNumber,
    this.continueSaved = false,
    this.howTo,
    this.showHowToFirst = false,
    this.onHowToShown,
    this.onOpenSettings,
    this.best = 0,
    this.syncLook,
    this.syncChanges,
    super.key,
  });

  /// The session view model wired by the composition root.
  final GameViewModel viewModel;

  /// The id of the game to play.
  final String gameId;

  /// The translation key of the game's name.
  final String nameKey;

  /// The level id for level-based games, or empty for endless games.
  final String levelId;

  /// The level number shown in the header, or null for endless games.
  final int? levelNumber;

  /// Whether to continue the last played/saved game instead of starting fresh.
  final bool continueSaved;

  /// The preferences: the symbols on the tiles (FR-18), the switches of the
  /// pause and the language of how to play.
  final SettingsViewModel settings;

  /// Draws cells of the board's shape; the composition root picks it (C-31).
  final IBoardRenderer renderer;

  /// The geometry of the board, to preview where a piece would land (C-31,
  /// ADR-0004).
  final ITopology topology;

  /// How the game is played; shown from the header and pause menu (FR-17).
  final HowToPlay? howTo;

  /// Whether [howTo] opens by itself once the game starts: the first time
  /// the game is played (FR-17).
  final bool showHowToFirst;

  /// Called after [howTo] opened by itself, so it does not open again.
  final VoidCallback? onHowToShown;

  /// Opens settings from the pause menu when provided.
  final VoidCallback? onOpenSettings;

  /// The best score stored for this game, for the HUD's best figure.
  final int best;

  /// What the sync icon of the game bar shows now; a guest's when null.
  final SyncLook Function()? syncLook;

  /// Tells when [syncLook] may have changed.
  final ViewModel? syncChanges;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _ActiveDrag {
  _ActiveDrag({
    required this.piece,
    required this.fromBoard,
    required this.startPointerGlobal,
    required this.originStackCenter,
    required this.currentStackCenter,
    this.originScale = 1,
    this.originCell,
    this.ownBoardCells = const {},
  });

  final PieceView piece;
  final bool fromBoard;
  final Offset startPointerGlobal;
  final Offset originStackCenter;
  final double originScale;
  final List<int>? originCell;
  final Set<String> ownBoardCells;

  /// Where the held piece's centre goes once fully lifted: the finger,
  /// raised by the renderer's lift rise.
  Offset currentStackCenter;
  List<int>? snappedTarget;
  List<List<int>> previewCells = const [];
  List<List<int>> blockedCells = const [];
  bool fits = false;
  bool isOutsideBoard = true;
  bool isSameOrigin = false;
}

class _ReturningPiece {
  const _ReturningPiece({
    required this.piece,
    required this.fromStackCenter,
    required this.toStackCenter,
    required this.hiddenBoardCells,
    this.fromScale = 1,
    this.toScale = 1,
    this.placing = false,
  });

  final PieceView piece;
  final Offset fromStackCenter;
  final Offset toStackCenter;
  final Set<String> hiddenBoardCells;
  final double fromScale;
  final double toScale;

  /// Whether the piece is settling on its target rather than going back.
  final bool placing;
}

/// The end of a game, kept while its sheet closes over the next one.
typedef _Ending = ({ResultSummary summary, MoveResult result, int seconds});

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  /// Short magnet radius (in board hex radii) to snap to the nearest valid
  /// neighboring cell when slightly off-center.
  static const double _magnetRadiusFactor = 1.45;

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _boardKey = GlobalKey();
  final GlobalKey _trayKey = GlobalKey();
  final Map<int, GlobalKey> _slotKeys = {};
  final ScrollController _trayScroll = ScrollController();

  late final AnimationController _returnController;
  late final AnimationController _liftController = AnimationController(
    vsync: this,
    duration: OnixMotion.lift,
  )..addListener(_repaint);
  late final AnimationController _hoverController = AnimationController(
    vsync: this,
    duration: OnixMotion.hover,
  )..addListener(_repaint);
  late final AnimationController _cascadeController = AnimationController(
    vsync: this,
  )..addListener(_repaint);

  /// The Sort cascade being played after a drop (spec §7.2); null otherwise.
  StackCascade? _cascade;
  late final AnimationController _lineController = AnimationController(
    vsync: this,
  )..addListener(_repaint);

  /// The Lines placement being played after a drop (spec §7.3); null
  /// otherwise.
  LineClear? _lineClear;
  late final AnimationController _labelController = AnimationController(
    vsync: this,
  )..addListener(_repaint);

  late final AnimationController _mergeController = AnimationController(
    vsync: this,
  )..addListener(_repaint);

  // How far the board has faded out for an undo (spec §7.5).
  late final AnimationController _fadeController = AnimationController(
    vsync: this,
  )..addListener(_repaint);

  late final AnimationController _turnController = AnimationController(
    vsync: this,
    duration: FitMotion.turnLength,
  )..addListener(_repaint);

  /// The tray piece turning (spec §7.4), or null.
  ({int slot, bool clockwise})? _turn;
  late final AnimationController _sheenController = AnimationController(
    vsync: this,
    duration: FitMotion.sheenLength,
  )..addListener(_repaint);

  /// The placed Fit piece the sheen crosses (spec §7.4), or null.
  ({List<List<int>> cells, String fill})? _sheen;
  late final AnimationController _waveController = AnimationController(
    vsync: this,
  )..addListener(_repaint);

  /// The wave of a completed Fit figure (spec §7.4), or null.
  FitWave? _wave;

  /// Ends with the wave being played.
  Future<void> _waved = Future.value();

  /// The veil that dims the stage when a game is lost (spec §7.6).
  late final AnimationController _dimController = AnimationController(
    vsync: this,
    duration: OnixMotion.loseDim,
  );
  late final AnimationController _waitController = AnimationController(
    vsync: this,
  );
  late final AnimationController _endingController = AnimationController(
    vsync: this,
    duration: OnixMotion.sheetIn,
    reverseDuration: OnixMotion.sheetOut,
  );
  late final Animation<double> _endingOpen = CurvedAnimation(
    parent: _endingController,
    curve: OnixMotion.easeOutCubic,
    reverseCurve: OnixMotion.easeInCubic,
  );

  /// The end of the game on its sheet (spec §6.5), or null while it plays
  /// or its last move is still on screen.
  _Ending? _ending;

  /// The Merge swipe being played (spec §7.5); null otherwise.
  MergeSlide? _mergeSlide;

  /// The combo label on screen (spec §7.3), or null.
  ({String text, String? sub})? _label;
  String _hoverKey = '';
  Timer? _ticker;
  final Stopwatch _displayClock = Stopwatch();
  int? _selectedSlot;
  int? _levelNumber;
  int _baseSeconds = 0;
  int _shownSeconds = 0;
  bool _pauseMenuOpen = false;
  bool _backgroundPaused = false;

  _ActiveDrag? _drag;
  _ReturningPiece? _returning;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _levelNumber = widget.levelNumber;
    _returnController =
        AnimationController(vsync: this, duration: OnixMotion.back)
          ..addListener(() {
            if (mounted) {
              setState(() {});
            }
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed &&
                mounted &&
                !(_returning?.placing ?? false)) {
              setState(() => _returning = null);
            }
          });
    widget.viewModel.addListener(_redraw);
    widget.syncChanges?.addListener(_syncChanged);
    widget.settings.addListener(_syncChanged);
    unawaited(_open());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final view = widget.viewModel.view;
    if (state == AppLifecycleState.paused) {
      if (view != null && view.phase == PhaseKind.playing) {
        _backgroundPaused = true;
        unawaited(widget.viewModel.pause());
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_backgroundPaused && !_pauseMenuOpen) {
        _backgroundPaused = false;
        widget.viewModel.resume();
      }
    }
  }

  Future<void> _open() async {
    final started = widget.continueSaved
        ? await widget.viewModel.continueGame(widget.gameId)
        : await widget.viewModel.start(widget.gameId, widget.levelId);
    if (!mounted) {
      return;
    }
    if (!started) {
      Navigator.of(context).pop();
      return;
    }
    _syncLevelNumber();
    _baseSeconds = widget.viewModel.view?.elapsedSeconds ?? 0;
    _shownSeconds = _baseSeconds;
    _displayClock
      ..reset()
      ..start();
    _ticker ??= Timer.periodic(OnixMotion.clockTick, (_) => _tick());
    setState(() => _selectedSlot = null);
    final howTo = widget.howTo;
    if (widget.showHowToFirst && howTo != null) {
      await _showHowToFirst(howTo);
    }
  }

  Future<void> _showHowToFirst(HowToPlay howTo) async {
    final vm = widget.viewModel;
    _pauseMenuOpen = true;
    await vm.pause();
    if (!mounted) {
      _pauseMenuOpen = false;
      return;
    }
    await _openHowTo(howTo);
    _pauseMenuOpen = false;
    widget.onHowToShown?.call();
    if (!mounted) {
      return;
    }
    vm.resume();
  }

  Future<void> _openHowTo(HowToPlay howTo) => showHowToPlay(
    context,
    howTo,
    settings: widget.settings,
    figures: widget.viewModel.view?.stats ?? const [],
  );

  Future<PauseChoice> _openPause() => showPauseMenu(
    context,
    subtitle: _pauseSubtitle(),
    opaque: widget.howTo?.stopsClock ?? false,
    quitKey: _levelNumber == null ? 'pauseQuit' : 'actionSeeLevels',
    settings: widget.settings,
  );

  void _syncLevelNumber() {
    final id = widget.viewModel.levelId;
    if (id.isEmpty) {
      return;
    }
    final parsed = int.tryParse(id.split('-').last);
    if (parsed != null) {
      _levelNumber = parsed;
    }
  }

  void _tick() {
    final view = widget.viewModel.view;
    if (view == null || view.phase != PhaseKind.playing) {
      _displayClock.stop();
      return;
    }
    final seconds = math.max(
      view.elapsedSeconds,
      _baseSeconds + _displayClock.elapsed.inSeconds,
    );
    if (seconds != _shownSeconds) {
      setState(() => _shownSeconds = seconds);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _displayClock.stop();
    _returnController.dispose();
    _liftController.dispose();
    _hoverController.dispose();
    _cascadeController.dispose();
    _lineController.dispose();
    _mergeController.dispose();
    _fadeController.dispose();
    _turnController.dispose();
    _sheenController.dispose();
    _waveController.dispose();
    _labelController.dispose();
    _dimController.dispose();
    _waitController.dispose();
    _endingController.dispose();
    _trayScroll.dispose();
    widget.viewModel.removeListener(_redraw);
    widget.syncChanges?.removeListener(_syncChanged);
    widget.settings.removeListener(_syncChanged);
    super.dispose();
  }

  void _syncChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _redraw() {
    if (!mounted) {
      return;
    }
    final view = widget.viewModel.view;
    if (view != null) {
      if (view.phase == PhaseKind.playing) {
        if (!_displayClock.isRunning) {
          _displayClock.start();
        }
      } else {
        _baseSeconds = math.max(
          view.elapsedSeconds,
          _baseSeconds + _displayClock.elapsed.inSeconds,
        );
        _displayClock
          ..stop()
          ..reset();
      }
      if (view.elapsedSeconds > _shownSeconds) {
        _baseSeconds = math.max(_baseSeconds, view.elapsedSeconds);
        _shownSeconds = view.elapsedSeconds;
      }
    }
    setState(() {});
  }

  // «‹Game› · ‹subtitle›» under «Pausa» (spec §6.5).
  String _pauseSubtitle() {
    final strings = AppStrings.of(context);
    return '${strings.text(widget.nameKey)} · ${_subtitle(strings)}';
  }

  Future<void> _pause() async {
    _cancelDrag();
    final vm = widget.viewModel;
    _pauseMenuOpen = true;
    _backgroundPaused = false;
    await vm.pause();
    if (!mounted) {
      _pauseMenuOpen = false;
      return;
    }
    var choice = await _openPause();
    while (choice == PauseChoice.howToPlay || choice == PauseChoice.settings) {
      if (!mounted) {
        _pauseMenuOpen = false;
        return;
      }
      if (choice == PauseChoice.howToPlay) {
        final howTo = widget.howTo;
        if (howTo != null) {
          await _openHowTo(howTo);
        }
      } else {
        widget.onOpenSettings?.call();
      }
      if (!mounted) {
        _pauseMenuOpen = false;
        return;
      }
      choice = await _openPause();
    }
    _pauseMenuOpen = false;
    if (!mounted) {
      return;
    }
    switch (choice) {
      case PauseChoice.restart:
        await _retry();
      case PauseChoice.quit:
        await _leaveAndPop();
      default:
        vm.resume();
    }
  }

  /// Once the last move has been seen: the end of the game on its sheet. A
  /// lost game dims the stage first (spec §7.6).
  Future<void> _conclude() async {
    final view = widget.viewModel.view;
    final summary = view?.summary;
    final result = widget.viewModel.lastResult;
    if (view == null || summary == null || result == null || _ending != null) {
      return;
    }
    final lost = view.phase == PhaseKind.lost;
    // Claimed now, so a second call while it dims does not open it twice.
    _ending = (
      summary: summary,
      result: result,
      seconds: math.max(_shownSeconds, view.elapsedSeconds),
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      _dimController.value = lost ? 1 : 0;
    } else if (lost) {
      await _dimController.forward(from: 0).orCancel.catchError((_) {});
    } else {
      await _wait(OnixMotion.winDelay);
    }
    if (mounted && _ending != null) {
      setState(() {});
      unawaited(_endingController.forward(from: 0));
    }
  }

  /// Waits [time] on the ticker, so it stops with the screen.
  Future<void> _wait(Duration time) async {
    _waitController.duration = time;
    await _waitController.forward(from: 0).orCancel.catchError((_) {});
  }

  void _closeEnding() {
    _dimController.value = 0;
    if (_ending == null) {
      return;
    }
    _endingController.reverse().whenCompleteOrCancel(() {
      if (mounted) {
        setState(() => _ending = null);
      }
    });
  }

  Future<void> _retry() async {
    _cancelDrag();
    await widget.viewModel.retry();
    if (!mounted) {
      return;
    }
    _closeEnding();
    _baseSeconds = 0;
    _displayClock
      ..reset()
      ..start();
    setState(() {
      _selectedSlot = null;
      _shownSeconds = 0;
    });
  }

  Future<void> _playNextLevel() async {
    _cancelDrag();
    final started = await widget.viewModel.playNextLevel();
    if (!mounted || !started) {
      return;
    }
    _closeEnding();
    _syncLevelNumber();
    _baseSeconds = 0;
    _displayClock
      ..reset()
      ..start();
    setState(() {
      _selectedSlot = null;
      _shownSeconds = 0;
    });
  }

  Future<void> _leaveAndPop() async {
    _cancelDrag();
    await widget.viewModel.leave();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _repaint() {
    if (mounted) {
      setState(() {});
    }
  }

  void _cancelDrag() {
    _returnController.stop();
    _drag = null;
    _returning = null;
    _hoverKey = '';
  }

  /// How far the held piece has risen, eased (specification §7.1).
  double get _lift => OnixMotion.easeOutCubic.transform(_liftController.value);

  /// The tray cell size of [piece]: smaller cells for larger pieces.
  static double _trayCellSize(PieceView piece) =>
      13.0 / math.sqrt(math.max(1, piece.cells.length).toDouble()) + 5.5;

  GlobalKey _keyForSlot(int slot) => _slotKeys.putIfAbsent(slot, GlobalKey.new);

  RenderBox? _boxOf(GlobalKey key) {
    final ctx = key.currentContext;
    final render = ctx?.findRenderObject();
    return render is RenderBox && render.hasSize ? render : null;
  }

  Offset _globalToStack(Offset global) {
    final stackBox = _boxOf(_stackKey);
    return stackBox == null ? global : stackBox.globalToLocal(global);
  }

  Offset? _slotCenterInStack(int slot) {
    final slotBox = _boxOf(_keyForSlot(slot));
    if (slotBox == null) {
      return null;
    }
    final centerGlobal = slotBox.localToGlobal(
      slotBox.size.center(Offset.zero),
    );
    return _globalToStack(centerGlobal);
  }

  bool _isOverTray(Offset global) {
    final trayBox = _boxOf(_trayKey);
    if (trayBox == null) {
      return false;
    }
    final local = trayBox.globalToLocal(global);
    return (Offset.zero & trayBox.size).contains(local);
  }

  double _currentBoardCellSize(SessionView view) {
    final boardBox = _boxOf(_boardKey);
    if (boardBox == null) {
      return 24;
    }
    return widget.renderer.fitted(view.board, boardBox.size).cellSize;
  }

  static String _cellKey(List<int> cell) => '${cell[0]},${cell[1]}';

  /// Whether the last drop is still settling or playing: no other piece is
  /// taken meanwhile (spec §7.1).
  bool get _resolving =>
      _cascade != null || _lineClear != null || (_returning?.placing ?? false);

  void _startTrayDrag(PieceView piece, Offset pointerGlobal, SessionView view) {
    if (view.phase != PhaseKind.playing ||
        !_picksPieces(view) ||
        piece.isPlaced ||
        _resolving) {
      return;
    }
    _returnController.stop();
    _returning = null;
    final origin =
        _slotCenterInStack(piece.slot) ?? _globalToStack(pointerGlobal);
    final drag = _ActiveDrag(
      piece: piece,
      fromBoard: false,
      startPointerGlobal: pointerGlobal,
      originStackCenter: origin,
      originScale: _trayCellSize(piece) / _currentBoardCellSize(view),
      currentStackCenter: _globalToStack(pointerGlobal),
    );
    _hoverKey = '';
    unawaited(_liftController.forward(from: 0));
    _updateHover(drag, pointerGlobal, view);
    setState(() {
      _selectedSlot = piece.slot;
      _drag = drag;
    });
  }

  bool _tryStartBoardPieceDrag(
    List<int> startCell,
    Offset pointerGlobal,
    SessionView view,
  ) {
    if (view.phase != PhaseKind.playing || _resolving) {
      return false;
    }
    final hit = view.board.cells.where(
      (c) =>
          c.position[0] == startCell[0] &&
          c.position[1] == startCell[1] &&
          c.fills.isNotEmpty,
    );
    if (hit.isEmpty || !widget.viewModel.canLiftPieceAt(startCell)) {
      return false;
    }
    final fill = hit.first.fills.last;
    PieceView? matched;
    for (final p in view.tray) {
      if (p.isPlaced && p.fill == fill) {
        matched = p;
        break;
      }
    }
    if (matched == null) {
      return false;
    }
    final boardBox = _boxOf(_boardKey);
    if (boardBox == null) {
      return false;
    }
    final renderer = widget.renderer.fitted(view.board, boardBox.size);
    final ownKeys = <String>{};
    var centroidLocal = Offset.zero;
    var count = 0;
    for (final c in view.board.cells) {
      if (c.fills.isNotEmpty && c.fills.last == fill) {
        ownKeys.add(_cellKey(c.position));
        centroidLocal += renderer.centreOf(c.position);
        count++;
      }
    }
    final originGlobal = count > 0
        ? boardBox.localToGlobal(centroidLocal / count.toDouble())
        : pointerGlobal;
    final originStack = _globalToStack(originGlobal);
    _returnController.stop();
    _returning = null;
    final drag = _ActiveDrag(
      piece: matched,
      fromBoard: true,
      startPointerGlobal: pointerGlobal,
      originStackCenter: originStack,
      currentStackCenter: originStack,
      originCell: List<int>.unmodifiable(startCell),
      ownBoardCells: Set<String>.unmodifiable(ownKeys),
    );
    _hoverKey = '';
    unawaited(_liftController.forward(from: 0));
    _updateHover(drag, pointerGlobal, view);
    setState(() => _drag = drag);
    return true;
  }

  void _updateDrag(Offset pointerGlobal, SessionView view) {
    final drag = _drag;
    if (drag == null) {
      return;
    }
    _updateHover(drag, pointerGlobal, view);
    setState(() {});
  }

  void _updateHover(_ActiveDrag drag, Offset pointerGlobal, SessionView view) {
    _measureHover(drag, pointerGlobal, view);
    final key = drag.previewCells.isEmpty
        ? ''
        : '${drag.fits}${drag.snappedTarget}';
    if (key != _hoverKey) {
      _hoverKey = key;
      if (key.isNotEmpty) {
        unawaited(_hoverController.forward(from: 0));
      }
    }
  }

  void _measureHover(_ActiveDrag drag, Offset pointerGlobal, SessionView view) {
    // The piece is held liftRise above the finger, and its target is read
    // 0.9 R below its centre, so the silhouette shows under the held piece
    // (specification §7.1).
    final held = widget.renderer.sized(_currentBoardCellSize(view));
    final heldGlobal = pointerGlobal.translate(0, -held.liftRise);
    drag.currentStackCenter = _globalToStack(heldGlobal);
    final visualGlobal = heldGlobal.translate(
      0,
      held.cellSize * OnixMotion.liftElev,
    );

    final boardBox = _boxOf(_boardKey);
    if (boardBox == null || _isOverTray(pointerGlobal)) {
      drag
        ..snappedTarget = null
        ..previewCells = const []
        ..fits = false
        ..isOutsideBoard = true
        ..isSameOrigin = false;
      return;
    }

    final renderer = widget.renderer.fitted(view.board, boardBox.size);
    final visualBoardLocal = boardBox.globalToLocal(visualGlobal);
    final middleCell = dropMiddleCell(widget.topology, drag.piece.cells);
    final drawnMiddleLocal =
        visualBoardLocal + renderer.pieceCellOffset(drag.piece, middleCell);
    final rawTarget = renderer.cellAt(drawnMiddleLocal, view.board);

    final boardLookup = <String, List<int>>{
      for (final c in view.board.cells) _cellKey(c.position): c.position,
    };
    final occupied = {
      for (final c in view.board.cells)
        if (c.fills.isNotEmpty &&
            !drag.ownBoardCells.contains(_cellKey(c.position)))
          _cellKey(c.position),
    };
    drag.blockedCells = const [];

    List<List<int>> boardCellsFor(List<int> target) => [
      for (final pos in dropFootprint(
        widget.topology,
        drag.piece.cells,
        target,
      ))
        if (boardLookup.containsKey(_cellKey(pos))) pos,
    ];

    bool sameAsOrigin(List<int> target) {
      if (!drag.fromBoard || drag.ownBoardCells.isEmpty) {
        return false;
      }
      final fp = dropFootprint(widget.topology, drag.piece.cells, target);
      return fp.length == drag.ownBoardCells.length &&
          fp.every((pos) => drag.ownBoardCells.contains(_cellKey(pos)));
    }

    bool targetFits(List<int> target) =>
        widget.viewModel.pieceFitsAt(drag.piece.slot, target) ||
        sameAsOrigin(target);

    if (targetFits(rawTarget)) {
      drag
        ..snappedTarget = rawTarget
        ..previewCells = boardCellsFor(rawTarget)
        ..fits = true
        ..isOutsideBoard = false
        ..isSameOrigin = sameAsOrigin(rawTarget);
      return;
    }

    // Short-radius magnet: snap to the closest valid immediate neighbor within
    // `_magnetRadiusFactor * cellSize` of the floating piece's middle cell.
    final magnetRadius = renderer.cellSize * _magnetRadiusFactor;
    List<int>? bestNeighbor;
    var bestDistance = double.infinity;
    for (final neighbor in widget.topology.neighborsOf(Coordinate(rawTarget))) {
      final candidate = [
        for (var i = 0; i < neighbor.dimension; i++) neighbor.component(i),
      ];
      final dist = (renderer.centreOf(candidate) - drawnMiddleLocal).distance;
      if (dist <= magnetRadius &&
          dist < bestDistance &&
          targetFits(candidate)) {
        bestDistance = dist;
        bestNeighbor = candidate;
      }
    }

    if (bestNeighbor != null) {
      drag
        ..snappedTarget = bestNeighbor
        ..previewCells = boardCellsFor(bestNeighbor)
        ..fits = true
        ..isOutsideBoard = false
        ..isSameOrigin = sameAsOrigin(bestNeighbor);
      return;
    }

    final overlappingBoardCells = boardCellsFor(rawTarget);
    if (overlappingBoardCells.isEmpty) {
      drag
        ..snappedTarget = null
        ..previewCells = const []
        ..fits = false
        ..isOutsideBoard = true
        ..isSameOrigin = false;
      return;
    }

    drag
      ..snappedTarget = rawTarget
      ..previewCells = overlappingBoardCells
      ..blockedCells = [
        for (final cell in overlappingBoardCells)
          if (occupied.contains(_cellKey(cell))) cell,
      ]
      ..fits = false
      ..isOutsideBoard = false
      ..isSameOrigin = false;
  }

  Future<void> _endDrag() async {
    final drag = _drag;
    if (drag == null) {
      return;
    }
    final lift = _lift;
    final heldCenter = _heldCenter(drag, lift);
    final heldScale = _heldScale(drag, lift);
    _liftController.stop();
    _hoverKey = '';
    setState(() => _drag = null);

    if (!drag.fromBoard) {
      if (drag.fits && drag.snappedTarget != null) {
        await _place(drag, heldCenter, heldScale);
        return;
      }
      _animateReturn(
        piece: drag.piece,
        from: heldCenter,
        to: _slotCenterInStack(drag.piece.slot) ?? drag.originStackCenter,
        fromScale: heldScale,
        toScale: drag.originScale,
      );
      return;
    }

    // Dragged an already placed piece from the board (FIT-8).
    if (drag.isOutsideBoard) {
      final originCell = drag.originCell;
      if (originCell != null) {
        await widget.viewModel.apply(PlayerIntent.lift(originCell));
      }
      return;
    }
    if (drag.isSameOrigin) {
      return;
    }
    if (drag.fits && drag.snappedTarget != null) {
      await _place(drag, heldCenter, heldScale);
      return;
    }
    _animateReturn(
      piece: drag.piece,
      from: heldCenter,
      to: drag.originStackCenter,
      fromScale: heldScale,
      hiddenBoardCells: drag.ownBoardCells,
    );
  }

  /// Drops the piece of [drag] on its target, from [center] at [scale]: it
  /// settles, the move is applied and all it starts plays in turn, up to the
  /// result when it ends the game.
  Future<void> _place(_ActiveDrag drag, Offset center, double scale) async {
    final target = drag.snappedTarget!;
    final before = _boardWithStack(target, drag.piece);
    final placed = [...drag.previewCells];
    final withPiece = _boardWithPiece(placed, drag.piece);
    await _settle(drag, center, scale);
    await widget.viewModel.apply(PlayerIntent.drop(drag.piece.slot, target));
    await _playCascade(before);
    await _playLineClear(withPiece, placed);
    _playFitSnap(placed, drag.piece.fill);
    if (mounted) {
      setState(() => _selectedSlot = null);
    }
    await _concludeOnceShown();
  }

  /// Drops tray [piece] with its middle on [cell] without a drag (a tap): it
  /// flies from its slot and plays like a drop.
  Future<void> _placeFromTray(
    PieceView piece,
    List<int> cell,
    SessionView view,
  ) async {
    final from = _slotCenterInStack(piece.slot);
    if (from == null || !widget.viewModel.pieceFitsAt(piece.slot, cell)) {
      await widget.viewModel.apply(PlayerIntent.drop(piece.slot, cell));
      return;
    }
    final scale = _trayCellSize(piece) / _currentBoardCellSize(view);
    final drag =
        _ActiveDrag(
            piece: piece,
            fromBoard: false,
            startPointerGlobal: Offset.zero,
            originStackCenter: from,
            currentStackCenter: from,
            originScale: scale,
          )
          ..snappedTarget = cell
          ..previewCells = dropFootprint(widget.topology, piece.cells, cell)
          ..fits = true;
    await _place(drag, from, scale);
  }

  /// The centre of the held piece, [lift] of the way from its slot to above
  /// the finger.
  Offset _heldCenter(_ActiveDrag drag, double lift) =>
      Offset.lerp(drag.originStackCenter, drag.currentStackCenter, lift)!;

  /// The scale of the held piece, [lift] of the way from its slot's to the
  /// board's.
  double _heldScale(_ActiveDrag drag, double lift) {
    final view = widget.viewModel.view;
    final held = view == null
        ? 1.0
        : widget.renderer.sized(_currentBoardCellSize(view)).liftScale;
    return drag.originScale + (held - drag.originScale) * lift;
  }

  /// Moves the released piece onto its target at the board's scale in
  /// 0.73 × `drop` (the prototype's `place`), before the move is applied.
  Future<void> _settle(_ActiveDrag drag, Offset from, double fromScale) async {
    final view = widget.viewModel.view;
    final boardBox = _boxOf(_boardKey);
    final target = drag.snappedTarget;
    if (view == null || boardBox == null || target == null || !mounted) {
      return;
    }
    final renderer = widget.renderer.fitted(view.board, boardBox.size);
    final middle = dropMiddleCell(widget.topology, drag.piece.cells);
    final local =
        renderer.centreOf(target) -
        renderer.pieceCellOffset(drag.piece, middle);
    final to = _globalToStack(boardBox.localToGlobal(local));
    setState(() {
      _returning = _ReturningPiece(
        piece: drag.piece,
        fromStackCenter: from,
        toStackCenter: to,
        hiddenBoardCells: drag.ownBoardCells,
        fromScale: fromScale,
        placing: true,
      );
    });
    _returnController.value = 0;
    // Sort drops in `drop`, Fit snaps in `fSnap`, Lines in 0.73 × `drop`
    // (the prototype's `place`), all easeOutCubic.
    await _returnController.animateTo(
      1,
      duration: widget.renderer.stacks
          ? OnixMotion.drop
          : view.trayUse == TrayUse.pickAndRotate
          ? OnixMotion.fSnap
          : OnixMotion.drop * .73,
      curve: OnixMotion.easeOutCubic,
    );
    if (mounted) {
      _returnController.value = 0;
      setState(() => _returning = null);
    }
  }

  void _animateReturn({
    required PieceView piece,
    required Offset from,
    required Offset to,
    double fromScale = 1,
    double toScale = 1,
    Set<String> hiddenBoardCells = const {},
  }) {
    if (!mounted) {
      return;
    }
    if ((from - to).distance < 1) {
      setState(() => _returning = null);
      return;
    }
    setState(() {
      _returning = _ReturningPiece(
        piece: piece,
        fromStackCenter: from,
        toStackCenter: to,
        hiddenBoardCells: hiddenBoardCells,
        fromScale: fromScale,
        toScale: toScale,
      );
    });
    _returnController.value = 0;
    unawaited(
      _returnController.animateTo(
        1,
        duration: OnixMotion.back,
        curve: Curves.linear,
      ),
    );
  }

  Future<void> _onCell(List<int> cell, SessionView view) async {
    if (view.phase != PhaseKind.playing || _resolving) {
      return;
    }
    if (view.trayUse == TrayUse.given) {
      await widget.viewModel.apply(PlayerIntent.tap(cell));
      await _concludeOnceShown();
      return;
    }
    if (!_picksPieces(view) || view.tray.isEmpty) {
      return;
    }
    final covered = view.board.cells.any(
      (c) =>
          c.position[0] == cell[0] &&
          c.position[1] == cell[1] &&
          c.fills.isNotEmpty,
    );
    if (covered && widget.viewModel.canLiftPieceAt(cell)) {
      await widget.viewModel.apply(PlayerIntent.lift(cell));
      return;
    }
    final slot = _pickedSlot(view.tray);
    if (slot != null) {
      await _placeFromTray(
        view.tray.firstWhere((p) => p.slot == slot),
        cell,
        view,
      );
    }
  }

  /// Whether the player picks or drags tray pieces onto the board.
  static bool _picksPieces(SessionView view) =>
      view.trayUse == TrayUse.pick || view.trayUse == TrayUse.pickAndRotate;

  void _onTrayPiece(PieceView piece, SessionView view) {
    if (piece.isPlaced) {
      return;
    }
    if (_pickedSlot(view.tray) != piece.slot) {
      setState(() => _selectedSlot = piece.slot);
    } else if (view.trayUse == TrayUse.pickAndRotate) {
      unawaited(widget.viewModel.apply(PlayerIntent.rotate(piece.slot)));
    }
  }

  /// The unplaced tray piece a tap on the board places: the one the player
  /// selected, or the only unplaced piece left.
  int? _pickedSlot(List<PieceView> tray) {
    final free = [
      for (final p in tray)
        if (!p.isPlaced) p,
    ];
    if (free.any((p) => p.slot == _selectedSlot)) {
      return _selectedSlot;
    }
    return free.length == 1 ? free.single.slot : null;
  }

  Future<void> _onSwipe(int direction, SessionView view) async {
    // One swipe is one move; swipes are ignored while one plays (§7.5).
    if (view.phase != PhaseKind.playing || _mergeSlide != null) {
      return;
    }
    final before = view.board;
    await widget.viewModel.apply(PlayerIntent.swipe(direction));
    final after = widget.viewModel.view?.board;
    final effects = widget.viewModel.lastEffects;
    if (after == null || !mounted || !MergeSlide.plays(effects)) {
      await _concludeOnceShown();
      return;
    }
    final slide = MergeSlide(
      before,
      after,
      effects,
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    setState(() => _mergeSlide = slide);
    _mergeController
      ..duration = slide.duration
      ..value = 0;
    await _mergeController.forward().orCancel.catchError((_) {});
    if (!mounted) {
      return;
    }
    setState(() => _mergeSlide = null);
    if (widget.viewModel.view?.phase == PhaseKind.lost && !slide.reduced) {
      await _wait(OnixMotion.mLoseWait);
    }
    await _concludeOnceShown();
  }

  /// Opens the result once the wave of a completed figure, if any, has
  /// passed.
  Future<void> _concludeOnceShown() async {
    await _waved;
    if (mounted) {
      await _conclude();
    }
  }

  /// Turns a tray piece 60° and plays its turn (spec §7.4, FIT-7).
  Future<void> _turnPiece(int slot, {required bool clockwise}) async {
    await widget.viewModel.apply(PlayerIntent.rotate(slot, clockwise ? 1 : -1));
    if (!mounted || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    setState(() => _turn = (slot: slot, clockwise: clockwise));
    await _turnController.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) {
      setState(() => _turn = null);
    }
  }

  /// The extra turn in radians of the tray piece in [slot].
  double _turnOf(int slot) {
    final turn = _turn;
    if (turn == null || turn.slot != slot) {
      return 0;
    }
    return FitMotion.turnAt(
          FitMotion.turnLength * _turnController.value,
          clockwise: turn.clockwise,
        ) *
        math.pi /
        180;
  }

  /// After a Fit piece snaps: the sheen across it and, when the figure is
  /// complete, the wave (spec §7.4).
  void _playFitSnap(List<List<int>> placed, String fill) {
    final view = widget.viewModel.view;
    if (view == null ||
        view.trayUse != TrayUse.pickAndRotate ||
        placed.isEmpty ||
        !mounted) {
      return;
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!reduced) {
      setState(() => _sheen = (cells: placed, fill: fill));
      _sheenController.forward(from: 0).whenCompleteOrCancel(() {
        if (mounted) {
          setState(() => _sheen = null);
        }
      });
    }
    if (view.phase != PhaseKind.won) {
      return;
    }
    final box = _boxOf(_boardKey);
    if (box == null) {
      return;
    }
    final renderer = widget.renderer.fitted(view.board, box.size);
    final wave = FitWave(
      [
        for (final cell in view.board.cells)
          if (cell.fills.isNotEmpty) cell.position,
      ],
      (cell) => renderer.centreOf(cell).dx,
      reduced: reduced,
    );
    setState(() => _wave = wave);
    _waveController.duration = wave.duration;
    _waved = _waveController.forward(from: 0).orCancel.catchError((_) {}).then((
      _,
    ) {
      if (mounted) {
        setState(() => _wave = null);
      }
    });
  }

  /// Undoes the last move; on a board without a tray (Merge) the board
  /// fades out in 100 ms and back with the state before (spec §7.5).
  Future<void> _undo(SessionView view) async {
    final fades =
        view.trayUse == TrayUse.none &&
        !MediaQuery.disableAnimationsOf(context) &&
        _mergeSlide == null;
    if (!fades) {
      widget.viewModel.undo();
      return;
    }
    final half = OnixMotion.undo * .5;
    await _fadeController
        .animateTo(1, duration: half, curve: OnixMotion.easeInOutCubic)
        .orCancel
        .catchError((_) {});
    widget.viewModel.undo();
    await _fadeController
        .animateTo(0, duration: half, curve: OnixMotion.easeInOutCubic)
        .orCancel
        .catchError((_) {});
  }

  /// The frame of the Merge swipe being played, or null.
  MergeFrame? get _mergeFrame {
    final slide = _mergeSlide;
    return slide?.frameAt(slide.duration * _mergeController.value);
  }

  String _subtitle(AppStrings strings) {
    final level = _levelNumber;
    return level == null
        ? strings.text('hudFreePlay')
        : strings.text('hudLevel', {'n': level});
  }

  // The bar and the figures of the HUD (spec §6.3); the sync icon follows
  // the player's sync while the game is open ([_syncChanged]).
  Widget _hud(AppStrings strings, SessionView view) {
    final playing = view.phase == PhaseKind.playing;
    final bar = GameBar(
      name: strings.text(widget.nameKey),
      subtitle: _subtitle(strings),
      sync: widget.syncLook?.call() ?? SyncLook.guest,
      offersUndo: view.offersUndo,
      offersRedo: view.offersRedo,
      onBack: () => unawaited(_leaveAndPop()),
      onUndo: view.canUndo ? () => unawaited(_undo(view)) : null,
      onRedo: view.canRedo ? widget.viewModel.redo : null,
      onPause: playing ? _pause : null,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        bar,
        FiguresRow(
          figures: view.stats,
          seconds: math.max(_shownSeconds, view.elapsedSeconds),
          best: widget.best,
        ),
      ],
    );
  }

  /// The board before a drop with [piece]'s stack already on [target]: the
  /// first frame of the cascade the drop starts.
  BoardView? _boardWithStack(List<int> target, PieceView piece) {
    final view = widget.viewModel.view;
    if (view == null || piece.cells.length != 1) {
      return null;
    }
    return BoardView([
      for (final cell in view.board.cells)
        _same(cell.position, target)
            ? CellView(cell.position, piece.fills, '', const [])
            : cell,
    ]);
  }

  /// The board with a Lines [piece] already on its [cells], or null when
  /// the game does not play the Lines placement (spec §7.3).
  BoardView? _boardWithPiece(List<List<int>> cells, PieceView piece) {
    final view = widget.viewModel.view;
    if (view == null ||
        view.trayUse != TrayUse.pick ||
        widget.renderer.stacks ||
        cells.isEmpty) {
      return null;
    }
    final keys = {for (final cell in cells) _cellKey(cell)};
    return BoardView([
      for (final cell in view.board.cells)
        keys.contains(_cellKey(cell.position))
            ? CellView(cell.position, [piece.fill], '', cell.marks)
            : cell,
    ]);
  }

  /// Plays the seat and the line clear of the last move, then its combo
  /// label (spec §7.3).
  Future<void> _playLineClear(BoardView? before, List<List<int>> placed) async {
    if (before == null || !mounted) {
      return;
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    final clear = LineClear(
      before,
      placed,
      widget.viewModel.lastEffects,
      widget.topology,
      reduced: reduced,
    );
    if (clear.duration > Duration.zero) {
      setState(() => _lineClear = clear);
      _lineController
        ..duration = clear.duration
        ..value = 0;
      await _lineController.forward().orCancel.catchError((_) {});
      if (!mounted) {
        return;
      }
      setState(() => _lineClear = null);
    }
    _showLineLabel(clear.lines);
  }

  /// Shows «Combo ×L» when a move cleared two or more lines, with the
  /// streak under it, or the streak alone (spec §7.3).
  void _showLineLabel(int lines) {
    final view = widget.viewModel.view;
    if (lines <= 0 || view == null || !mounted) {
      return;
    }
    final strings = AppStrings.of(context);
    final streak = view.stats
        .where((s) => s.labelKey == 'hudStreak')
        .map((s) => s.value)
        .firstOrNull;
    final streakText = streak == null || streak == '—'
        ? null
        : '${strings.text('hudStreak')} $streak';
    if (lines < 2 && streakText == null) {
      return;
    }
    setState(() {
      _label = lines >= 2
          ? (
              text: strings.text('labelCombo', {'lines': lines}),
              sub: streakText,
            )
          : (text: streakText!, sub: null);
    });
    _labelController
      ..duration = LineClear.labelLength
      ..forward(from: 0).whenCompleteOrCancel(() {
        if (mounted) {
          setState(() => _label = null);
        }
      });
  }

  static bool _same(List<int> a, List<int> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);

  /// Plays the stack cascade of the last move, if it had one (spec §7.2).
  Future<void> _playCascade(BoardView? before) async {
    final effects = widget.viewModel.lastEffects;
    if (before == null || !mounted || !StackCascade.plays(effects)) {
      return;
    }
    final cascade = StackCascade(
      before,
      effects,
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    setState(() => _cascade = cascade);
    _cascadeController
      ..duration = cascade.duration
      ..value = 0;
    await _cascadeController.forward().orCancel.catchError((_) {});
    if (mounted) {
      setState(() => _cascade = null);
    }
  }

  /// The frame of the cascade being played, or null.
  StackFrame? get _cascadeFrame {
    final cascade = _cascade;
    return cascade?.frameAt(cascade.duration * _cascadeController.value);
  }

  /// The frame of the Lines placement being played, or null.
  LineFrame? get _lineFrame {
    final clear = _lineClear;
    return clear?.frameAt(clear.duration * _lineController.value);
  }

  /// The tiles a Sort cascade or a Lines placement draws apart from the
  /// board, as one frame.
  StackFrame? get _looseFrame {
    final cascade = _cascadeFrame;
    if (cascade != null) {
      return cascade;
    }
    final line = _lineFrame;
    if (line == null) {
      return null;
    }
    return (
      board: line.board,
      flights: const <FlyingTile>[],
      loose: [
        for (final c in line.cells)
          (
            fill: c.fill,
            at: c.at,
            level: 0,
            // The prototype adds the Lines tile at .4 of the flash.
            light: .4 * c.light,
            scale: c.scale,
            opacity: c.opacity,
          ),
      ],
    );
  }

  BoardView _presentedBoard(BoardView board) {
    final frame = _looseFrame;
    if (frame != null) {
      return frame.board;
    }
    final merge = _mergeFrame;
    if (merge != null) {
      return merge.board;
    }
    final hidden = _drag?.ownBoardCells ?? _returning?.hiddenBoardCells;
    if (hidden == null || hidden.isEmpty) {
      return board;
    }
    return BoardView([
      for (final cell in board.cells)
        hidden.contains(_cellKey(cell.position))
            ? CellView(cell.position, const [], '', cell.marks)
            : cell,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final view = widget.viewModel.view;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_leaveAndPop());
        }
      },
      child: OnixScaffold(
        key: ScreenKeys.gameEntry,
        body: view == null
            ? const SizedBox.shrink()
            : _body(context, strings, view),
      ),
    );
  }

  Widget _body(BuildContext context, AppStrings strings, SessionView view) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = BoardPalette.of(context);
    final tray = view.tray;
    final selected = _pickedSlot(tray);
    final showRotate =
        view.phase == PhaseKind.playing &&
        selected != null &&
        view.trayUse == TrayUse.pickAndRotate;
    final noticeKey = widget.viewModel.noticeKey;
    final showRotateButtons = view.trayUse == TrayUse.pickAndRotate;
    final hint = view.hintKeys.map(strings.text).join(' · ');

    final activeDrag = _drag;
    final returning = _returning;
    PieceView? floatingPiece;
    Offset? floatingCenter;
    var floatingScale = 1.0;
    var floatingLift = 0.0;
    var floatingShadow = false;
    if (activeDrag != null) {
      floatingPiece = activeDrag.piece;
      floatingLift = _lift;
      floatingCenter = _heldCenter(activeDrag, floatingLift);
      floatingScale = _heldScale(activeDrag, floatingLift);
      floatingShadow = true;
    } else if (returning != null) {
      floatingPiece = returning.piece;
      final t = OnixMotion.easeOutCubic.transform(_returnController.value);
      floatingCenter = Offset.lerp(
        returning.fromStackCenter,
        returning.toStackCenter,
        t,
      );
      floatingScale =
          returning.fromScale + (returning.toScale - returning.fromScale) * t;
    }

    // A held piece leaves its slot outlined; one going back or settling
    // leaves it empty (specification §7.1).
    final outlinedTraySlot = activeDrag != null && !activeDrag.fromBoard
        ? activeDrag.piece.slot
        : null;
    final liftedTraySlot =
        outlinedTraySlot ??
        (returning != null && returning.hiddenBoardCells.isEmpty
            ? returning.piece.slot
            : null);

    final stage = SafeArea(
      // A touch the system cancels (a call, a system gesture) ends an accepted
      // pan with `onPanEnd`, which would drop or remove the piece. The drag is
      // discarded first, so it applies nothing.
      child: Listener(
        onPointerCancel: (_) => setState(_cancelDrag),
        child: Stack(
          key: _stackKey,
          children: [
            Column(
              children: [
                _hud(strings, view),
                if (showRotate)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        key: ScreenKeys.rotateButton,
                        tooltip: strings.text('actionRotate'),
                        onPressed: () => unawaited(
                          widget.viewModel.apply(PlayerIntent.rotate(selected)),
                        ),
                        icon: const Icon(Icons.rotate_right),
                      ),
                    ],
                  ),
                Expanded(
                  child: view.boardHidden
                      ? Center(
                          key: ScreenKeys.boardHidden,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.visibility_off,
                                size: 48,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                strings.text('pauseBoardHidden'),
                                style: theme.textTheme.bodyLarge,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : _ShakeAndLabel(
                          shake: _lineFrame?.shake ?? Offset.zero,
                          opacity: 1 - _fadeController.value,
                          label: _label,
                          labelFrame: LineClear.labelAt(
                            LineClear.labelLength * _labelController.value,
                            reduced: MediaQuery.disableAnimationsOf(context),
                          ),
                          child: _BoardArea(
                            renderer: widget.renderer,
                            boardKey: _boardKey,
                            board: _presentedBoard(view.board),
                            boardHidden: view.boardHidden,
                            previewCells: activeDrag?.previewCells ?? const [],
                            previewValid: activeDrag?.fits ?? false,
                            previewFill: activeDrag?.piece.fill ?? '',
                            previewBlocked:
                                activeDrag?.blockedCells ?? const [],
                            previewOpacity: _hoverController.value,
                            cascade: _looseFrame,
                            merge: _mergeFrame,
                            sheen: _sheen == null
                                ? null
                                : (
                                    cells: _sheen!.cells,
                                    fill: _sheen!.fill,
                                    progress: FitMotion.sheenAt(
                                      FitMotion.sheenLength *
                                          _sheenController.value,
                                    ),
                                  ),
                            wave: _wave,
                            waveAt:
                                (_wave?.duration ?? Duration.zero) *
                                _waveController.value,
                            palette: palette,
                            symbols: widget.settings.current.tileSymbols,
                            onCell: (cell) => unawaited(_onCell(cell, view)),
                            onSwipe: (dir) => unawaited(_onSwipe(dir, view)),
                            onTryStartPieceDrag: (cell, global) =>
                                _tryStartBoardPieceDrag(cell, global, view),
                            onPieceDragUpdate: (global) =>
                                _updateDrag(global, view),
                            onPieceDragEnd: () => unawaited(_endDrag()),
                            onPieceDragCancel: () => setState(_cancelDrag),
                          ),
                        ),
                ),
                if (view.trayUse == TrayUse.given && tray.isNotEmpty)
                  CustomPaint(
                    painter: _TrayBoxPainter(palette, 26),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          for (final piece in tray)
                            Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: _PieceTile(
                                renderer: widget.renderer,
                                slotKey: _keyForSlot(piece.slot),
                                piece: piece,
                                palette: palette,
                                selected: true,
                                liftedFromTray: false,
                                outlined: false,
                                showRotateButtons: false,
                                rotateTooltip: '',
                                scrollController: _trayScroll,
                                onTap: null,
                                onRotateLeft: null,
                                onRotateRight: null,
                                onDragStart: (_) {},
                                onDragUpdate: (_) {},
                                onDragEnd: () {},
                                onDragCancel: () {},
                              ),
                            ),
                          Expanded(
                            child: Text(
                              hint,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_picksPieces(view) && tray.isNotEmpty)
                  Transform.translate(
                    offset: _lineFrame?.shake ?? Offset.zero,
                    child: CustomPaint(
                      painter: _TrayBoxPainter(
                        palette,
                        showRotateButtons ? 22 : 26,
                      ),
                      child: Container(
                        key: _trayKey,
                        height: showRotateButtons ? 142 : 108,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                controller: _trayScroll,
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: math.max(
                                      0,
                                      constraints.maxWidth - 24,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (var i = 0; i < tray.length; i++) ...[
                                        if (i > 0) const SizedBox(width: 10),
                                        _PieceTile(
                                          renderer: widget.renderer,
                                          slotKey: _keyForSlot(tray[i].slot),
                                          piece: tray[i],
                                          palette: palette,
                                          selected:
                                              !tray[i].isPlaced &&
                                              tray[i].slot == selected,
                                          liftedFromTray:
                                              tray[i].slot == liftedTraySlot,
                                          outlined:
                                              tray[i].slot == outlinedTraySlot,
                                          showRotateButtons: showRotateButtons,
                                          turn: _turnOf(tray[i].slot),
                                          rotateTooltip: strings.text(
                                            'actionRotate',
                                          ),
                                          scrollController: _trayScroll,
                                          onTap: tray[i].isPlaced
                                              ? null
                                              : () =>
                                                    _onTrayPiece(tray[i], view),
                                          onRotateLeft: tray[i].canRotate
                                              ? () => unawaited(
                                                  _turnPiece(
                                                    tray[i].slot,
                                                    clockwise: false,
                                                  ),
                                                )
                                              : null,
                                          onRotateRight: tray[i].canRotate
                                              ? () => unawaited(
                                                  _turnPiece(
                                                    tray[i].slot,
                                                    clockwise: true,
                                                  ),
                                                )
                                              : null,
                                          onDragStart: (global) =>
                                              _startTrayDrag(
                                                tray[i],
                                                global,
                                                view,
                                              ),
                                          onDragUpdate: (global) =>
                                              _updateDrag(global, view),
                                          onDragEnd: () =>
                                              unawaited(_endDrag()),
                                          onDragCancel: () =>
                                              setState(_cancelDrag),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                  )
                else if (hint.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      hint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
            if (floatingPiece != null && floatingCenter != null)
              DraggedPiece(
                piece: floatingPiece,
                center: floatingCenter,
                renderer: widget.renderer.sized(_currentBoardCellSize(view)),
                palette: palette,
                symbols: widget.settings.current.tileSymbols,
                scale: floatingScale,
                lift: floatingLift,
                shadow: floatingShadow,
              ),
            if (noticeKey.isNotEmpty)
              Positioned(
                top: _noticeTop,
                left: 8,
                right: 8,
                child: Center(
                  child: OnixToast(
                    key: ScreenKeys.noticeBanner,
                    text: strings.text(noticeKey, widget.viewModel.noticeArgs),
                    strong: [
                      for (final value in widget.viewModel.noticeArgs.values)
                        '$value',
                    ],
                    onGone: widget.viewModel.clearNotice,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final ending = _ending;
    if (ending == null) {
      return stage;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        stage,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _dimController,
            builder: (context, _) => ColoredBox(
              color: _dim.withValues(
                alpha:
                    .55 *
                    OnixMotion.easeInOutCubic.transform(_dimController.value),
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _endingOpen,
          builder: (context, sheet) => _endingController.isDismissed
              ? const SizedBox.shrink()
              : OnixSheetFrame(open: _endingOpen.value, sheet: sheet!),
          child: OnixSheetBox(
            child: ResultSheet(
              summary: ending.summary,
              result: ending.result,
              seconds: ending.seconds,
              best: widget.best,
              leaveKey: _levelNumber == null ? 'actionHome' : 'actionLevels',
              onNext: () => unawaited(_playNextLevel()),
              onRetry: () => unawaited(_retry()),
              onLeave: () => unawaited(_leaveAndPop()),
            ),
          ),
        ),
      ],
    );
  }

  /// Where the notice goes: 124 under the safe area (spec §2.4).
  static const double _noticeTop = 124;

  static const Color _dim = Color(0xFF08090A);
}

/// The board, scaled to the space it gets, handling cell taps, placed-piece
/// relocation drags, and 6-direction swipes (ADR-0004, FIT-8).
/// The board moved by the stage shake of a combo, with the combo label
/// over its centre (spec §7.3, the prototype's `label`).
class _ShakeAndLabel extends StatelessWidget {
  const _ShakeAndLabel({
    required this.shake,
    required this.opacity,
    required this.label,
    required this.labelFrame,
    required this.child,
  });

  final Offset shake;
  final double opacity;
  final ({String text, String? sub})? label;
  final LabelFrame labelFrame;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: opacity.clamp(0, 1),
          child: Transform.translate(offset: shake, child: child),
        ),
        if (label != null)
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: Offset(0, -labelFrame.rise),
                child: Transform.scale(
                  scale: labelFrame.scale,
                  child: Opacity(
                    opacity: labelFrame.opacity.clamp(0, 1),
                    child: Column(
                      key: ScreenKeys.comboLabel,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label.text,
                          style: const TextStyle(
                            fontFamily: OnixType.family,
                            fontSize: 34,
                            fontWeight: FontWeight.w600,
                            height: 1,
                            color: OnixColors.ivory,
                            shadows: [
                              Shadow(
                                color: Color(0x80000000),
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                        if (label.sub != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              label.sub!,
                              style: const TextStyle(
                                fontFamily: OnixType.family,
                                fontSize: 16,
                                height: 1,
                                color: OnixColors.gold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BoardArea extends StatefulWidget {
  const _BoardArea({
    required this.renderer,
    required this.boardKey,
    required this.board,
    required this.boardHidden,
    required this.previewCells,
    required this.previewValid,
    required this.previewFill,
    required this.previewBlocked,
    required this.previewOpacity,
    required this.cascade,
    required this.merge,
    required this.sheen,
    required this.wave,
    required this.waveAt,
    required this.palette,
    required this.symbols,
    required this.onCell,
    required this.onSwipe,
    required this.onTryStartPieceDrag,
    required this.onPieceDragUpdate,
    required this.onPieceDragEnd,
    required this.onPieceDragCancel,
  });

  final IBoardRenderer renderer;
  final GlobalKey boardKey;
  final BoardView board;
  final bool boardHidden;
  final List<List<int>> previewCells;
  final bool previewValid;
  final String previewFill;
  final List<List<int>> previewBlocked;
  final double previewOpacity;
  final StackFrame? cascade;
  final MergeFrame? merge;
  final ({List<List<int>> cells, String fill, double progress})? sheen;
  final FitWave? wave;
  final Duration waveAt;
  final Map<String, Color> palette;
  final bool symbols;
  final void Function(List<int> cell) onCell;
  final void Function(int direction) onSwipe;
  final bool Function(List<int> cell, Offset globalPosition)
  onTryStartPieceDrag;
  final void Function(Offset globalPosition) onPieceDragUpdate;
  final VoidCallback onPieceDragEnd;
  final VoidCallback onPieceDragCancel;

  @override
  State<_BoardArea> createState() => _BoardAreaState();
}

class _BoardAreaState extends State<_BoardArea> {
  Offset _panDelta = Offset.zero;
  bool _draggingBoardPiece = false;
  // Where the finger landed. The pan is recognized only after it moved past
  // the touch slop, which can already be another cell.
  DragDownDetails? _down;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final renderer = widget.renderer.fitted(
        widget.board,
        constraints.biggest,
      );
      return SizedBox(
        key: widget.boardKey,
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        child: GestureDetector(
          key: ScreenKeys.board,
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (renderer.hitsCell(details.localPosition, widget.board)) {
              widget.onCell(
                renderer.cellAt(details.localPosition, widget.board),
              );
            }
          },
          onPanDown: (details) => _down = details,
          onPanStart: (details) {
            _panDelta = Offset.zero;
            _draggingBoardPiece = false;
            final local = _down?.localPosition ?? details.localPosition;
            if (renderer.hitsCell(local, widget.board)) {
              _draggingBoardPiece = widget.onTryStartPieceDrag(
                renderer.cellAt(local, widget.board),
                _down?.globalPosition ?? details.globalPosition,
              );
              if (_draggingBoardPiece) {
                widget.onPieceDragUpdate(details.globalPosition);
              }
            }
          },
          onPanUpdate: (details) {
            if (_draggingBoardPiece) {
              widget.onPieceDragUpdate(details.globalPosition);
            } else {
              _panDelta += details.delta;
            }
          },
          onPanEnd: (_) {
            if (_draggingBoardPiece) {
              _draggingBoardPiece = false;
              widget.onPieceDragEnd();
              return;
            }
            if (renderer.isSwipe(_panDelta)) {
              widget.onSwipe(renderer.directionOf(_panDelta));
            }
            _panDelta = Offset.zero;
          },
          onPanCancel: () {
            if (_draggingBoardPiece) {
              _draggingBoardPiece = false;
              widget.onPieceDragCancel();
            }
            _panDelta = Offset.zero;
          },
          child: CustomPaint(
            size: constraints.biggest,
            painter: _BoardPainter(
              renderer: renderer,
              board: widget.board,
              boardHidden: widget.boardHidden,
              previewCells: widget.previewCells,
              previewValid: widget.previewValid,
              previewFill: widget.previewFill,
              previewBlocked: widget.previewBlocked,
              previewOpacity: widget.previewOpacity,
              cascade: widget.cascade,
              merge: widget.merge,
              sheen: widget.sheen,
              wave: widget.wave,
              waveAt: widget.waveAt,
              palette: widget.palette,
              symbols: widget.symbols,
            ),
          ),
        ),
      );
    },
  );
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.renderer,
    required this.board,
    required this.boardHidden,
    required this.previewCells,
    required this.previewValid,
    required this.previewFill,
    required this.previewBlocked,
    required this.previewOpacity,
    required this.cascade,
    required this.merge,
    required this.sheen,
    required this.wave,
    required this.waveAt,
    required this.palette,
    required this.symbols,
  });

  final IBoardRenderer renderer;
  final BoardView board;
  final bool boardHidden;
  final List<List<int>> previewCells;
  final bool previewValid;
  final String previewFill;
  final List<List<int>> previewBlocked;
  final double previewOpacity;
  final StackFrame? cascade;
  final MergeFrame? merge;
  final ({List<List<int>> cells, String fill, double progress})? sheen;
  final FitWave? wave;
  final Duration waveAt;
  final Map<String, Color> palette;
  final bool symbols;

  @override
  void paint(Canvas canvas, Size size) {
    if (!boardHidden) {
      renderer.paint(canvas, board, palette, symbols);
      final frame = cascade;
      if (frame != null) {
        _paintCascade(canvas, frame);
      }
      final merge = this.merge;
      if (merge != null) {
        _paintMerge(canvas, merge);
      }
      final wave = this.wave;
      if (wave != null) {
        _paintWave(canvas, wave);
      }
      final sheen = this.sheen;
      if (sheen != null) {
        renderer.paintSheen(
          canvas,
          sheen.cells,
          palette[sheen.fill] ?? const Color(0xFF888888),
          sheen.progress,
        );
      }
      if (previewCells.isNotEmpty) {
        renderer.paintPreview(
          canvas,
          previewCells,
          previewValid,
          palette,
          fill: previewFill,
          blocked: previewBlocked,
          opacity: previewOpacity,
        );
      }
    }
  }

  /// The loose tiles of a Sort cascade, lower ones first, then the flying
  /// ones on their arcs (spec §7.2).
  void _paintCascade(Canvas canvas, StackFrame frame) {
    final loose = [...frame.loose]..sort((a, b) => a.level - b.level);
    for (final tile in loose) {
      renderer.paintLooseTile(
        canvas,
        tile.fill,
        palette,
        renderer.stackTileCentre(tile.at, tile.level),
        light: tile.light,
        scale: tile.scale,
        opacity: tile.opacity,
      );
    }
    // The arc peaks 0.75 cell widths above the taller of the two stacks.
    final lift = renderer.cellSize * math.sqrt(3) * OnixMotion.sortArc;
    for (final tile in frame.flights) {
      final from = renderer.stackTileCentre(tile.from, tile.fromLevel);
      final to = renderer.stackTileCentre(tile.to, tile.toLevel);
      final peak =
          math.min(
            renderer.stackTileCentre(tile.from, tile.peakFrom).dy,
            renderer.stackTileCentre(tile.to, tile.peakTo).dy,
          ) -
          lift;
      final h = (from.dy + to.dy) / 2 - peak;
      final e = tile.progress;
      final at = Offset(
        from.dx + (to.dx - from.dx) * e,
        from.dy + (to.dy - from.dy) * e - 4 * h * e * (1 - e),
      );
      final base = renderer.centreOf(tile.from);
      final end = renderer.centreOf(tile.to);
      renderer.paintLooseTile(
        canvas,
        tile.fill,
        palette,
        at,
        flip: math.cos(math.pi * e).abs(),
        angle: math.atan2(end.dy - base.dy, end.dx - base.dx),
      );
    }
  }

  /// The completed Fit figure, raised and lit column by column (§7.4).
  void _paintWave(Canvas canvas, FitWave wave) {
    for (final cell in board.cells) {
      if (cell.fills.isEmpty) {
        continue;
      }
      final w = wave.cellAt(cell.position, waveAt);
      if (w.lift == 0 && w.light == 0) {
        continue;
      }
      renderer.paintLooseTile(
        canvas,
        cell.fills.last,
        palette,
        renderer.centreOf(cell.position) - Offset(0, w.lift),
        light: .35 * w.light,
      );
    }
  }

  /// The sliding, pulsing and new tiles of a Merge swipe, back ones first
  /// (spec §7.5): stretched 1 + .06 s along the swipe and 1 − .05 s across.
  void _paintMerge(Canvas canvas, MergeFrame frame) {
    final placed = [
      for (final tile in frame.tiles)
        (
          tile: tile,
          at: Offset.lerp(
            renderer.centreOf(tile.from),
            renderer.centreOf(tile.to),
            tile.progress,
          )!,
        ),
    ]..sort((a, b) => a.at.dy.compareTo(b.at.dy));
    for (final (:tile, :at) in placed) {
      final from = renderer.centreOf(tile.from);
      final to = renderer.centreOf(tile.to);
      renderer.paintLooseTile(
        canvas,
        tile.label,
        palette,
        at,
        light: tile.light,
        scale: tile.scale,
        opacity: tile.opacity,
        flip: 1 + .06 * tile.stretch,
        across: 1 - .05 * tile.stretch,
        angle: math.atan2(to.dy - from.dy, to.dx - from.dx),
        oldLabel: tile.oldLabel,
        labelScale: tile.labelScale,
        labelOpacity: tile.labelOpacity,
      );
    }
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) => true;
}

/// One tray piece card: draggable onto the board, tappable as an accessible
/// selection alternative, attenuated while placed on the board, and carrying
/// 60° left/right rotation buttons when the game's tray pieces rotate.
class _PieceTile extends StatefulWidget {
  const _PieceTile({
    required this.renderer,
    required this.slotKey,
    required this.piece,
    required this.palette,
    required this.selected,
    required this.liftedFromTray,
    required this.outlined,
    required this.showRotateButtons,
    this.turn = 0,
    required this.rotateTooltip,
    required this.scrollController,
    required this.onTap,
    required this.onRotateLeft,
    required this.onRotateRight,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onDragCancel,
  });

  final IBoardRenderer renderer;
  final GlobalKey slotKey;
  final PieceView piece;
  final Map<String, Color> palette;
  final bool selected;
  final bool liftedFromTray;

  /// Whether the slot shows the dashed outline of its held piece.
  final bool outlined;
  final bool showRotateButtons;

  /// The extra turn in radians while the piece turns (spec §7.4).
  final double turn;
  final String rotateTooltip;
  final ScrollController scrollController;
  final VoidCallback? onTap;
  final VoidCallback? onRotateLeft;
  final VoidCallback? onRotateRight;
  final void Function(Offset globalPosition) onDragStart;
  final void Function(Offset globalPosition) onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback onDragCancel;

  @override
  State<_PieceTile> createState() => _PieceTileState();
}

enum _TrayPanMode { undecided, scrollingTray, draggingPiece }

class _PieceTileState extends State<_PieceTile> {
  _TrayPanMode _mode = _TrayPanMode.undecided;
  Offset _startGlobal = Offset.zero;

  bool get _trayCanScroll =>
      widget.scrollController.hasClients &&
      widget.scrollController.position.maxScrollExtent > 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hexSize = _GameScreenState._trayCellSize(widget.piece);
    final opacity = widget.piece.isPlaced ? 0.3 : 1.0;

    return Opacity(
      opacity: opacity,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: widget.selected ? colors.secondary : colors.outline,
            width: widget.selected ? 3 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              key: ScreenKeys.traySlot(widget.piece.slot),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTap: widget.onTap,
              onPanStart: widget.piece.isPlaced
                  ? null
                  : (details) {
                      _startGlobal = details.globalPosition;
                      if (!_trayCanScroll) {
                        _mode = _TrayPanMode.draggingPiece;
                        widget.onDragStart(details.globalPosition);
                      } else {
                        _mode = _TrayPanMode.undecided;
                      }
                    },
              onPanUpdate: widget.piece.isPlaced
                  ? null
                  : (details) {
                      if (_mode == _TrayPanMode.undecided) {
                        final delta = details.globalPosition - _startGlobal;
                        if (delta.distance < 8) {
                          return;
                        }
                        if (_trayCanScroll &&
                            delta.dx.abs() > delta.dy.abs() * 1.8 &&
                            delta.dy > -8) {
                          _mode = _TrayPanMode.scrollingTray;
                        } else {
                          _mode = _TrayPanMode.draggingPiece;
                          widget.onDragStart(_startGlobal);
                        }
                      }
                      if (_mode == _TrayPanMode.scrollingTray &&
                          _trayCanScroll) {
                        final pos = widget.scrollController.position;
                        widget.scrollController.jumpTo(
                          (widget.scrollController.offset - details.delta.dx)
                              .clamp(0.0, pos.maxScrollExtent),
                        );
                      } else if (_mode == _TrayPanMode.draggingPiece) {
                        widget.onDragUpdate(details.globalPosition);
                      }
                    },
              onPanEnd: widget.piece.isPlaced
                  ? null
                  : (_) {
                      if (_mode == _TrayPanMode.draggingPiece) {
                        widget.onDragEnd();
                      }
                      _mode = _TrayPanMode.undecided;
                    },
              onPanCancel: widget.piece.isPlaced
                  ? null
                  : () {
                      if (_mode == _TrayPanMode.draggingPiece) {
                        widget.onDragCancel();
                      }
                      _mode = _TrayPanMode.undecided;
                    },
              child: SizedBox(
                key: widget.slotKey,
                width: 96,
                height: widget.showRotateButtons ? 74 : 88,
                child: Transform.rotate(
                  angle: widget.turn,
                  child: CustomPaint(
                    painter: _PiecePainter(
                      widget.renderer.sized(hexSize),
                      widget.piece,
                      widget.palette,
                      shown: !widget.liftedFromTray,
                      outlined: widget.outlined,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.showRotateButtons)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      key: ScreenKeys.trayRotateLeft(widget.piece.slot),
                      tooltip: widget.rotateTooltip,
                      onPressed: widget.onRotateLeft,
                      icon: const Icon(Icons.rotate_left, size: 20),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      key: ScreenKeys.trayRotateRight(widget.piece.slot),
                      tooltip: widget.rotateTooltip,
                      onPressed: widget.onRotateRight,
                      icon: const Icon(Icons.rotate_right, size: 20),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(
    this.renderer,
    this.piece,
    this.palette, {
    this.shown = true,
    this.outlined = false,
  });

  final IBoardRenderer renderer;
  final PieceView piece;
  final Map<String, Color> palette;
  final bool shown;
  final bool outlined;

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero);
    if (outlined) {
      renderer.paintSlotOutline(canvas, piece, at);
    }
    if (shown) {
      renderer.paintPiece(canvas, piece, at, palette);
    }
  }

  @override
  bool shouldRepaint(_PiecePainter oldDelegate) => true;
}

/// The Ónix tray box behind the tray pieces (specification §5.4), inset 10
/// from the screen sides like the prototype's tray.
class _TrayBoxPainter extends CustomPainter {
  _TrayBoxPainter(this.palette, this.radius);

  final Map<String, Color> palette;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) => BoardPalette.trayOf(palette).paintBox(
    canvas,
    Rect.fromLTWH(10, 0, size.width - 20, size.height),
    radius,
  );

  @override
  bool shouldRepaint(_TrayBoxPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.palette != palette;
}
