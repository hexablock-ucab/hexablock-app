import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/pause_menu.dart';
import '../l10n/app_strings.dart';
import '../rendering/board_palette.dart';
import '../rendering/board_renderer.dart';
import '../screen_keys.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';
import 'dragged_piece.dart';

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
    required this.symbols,
    this.levelId = '',
    this.levelNumber,
    this.continueSaved = false,
    this.howTo,
    this.showHowToFirst = false,
    this.onHowToShown,
    this.onOpenSettings,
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

  /// Whether tiles show a symbol besides their color (FR-18).
  final bool symbols;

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
    this.originCell,
    this.ownBoardCells = const {},
  });

  final PieceView piece;
  final bool fromBoard;
  final Offset startPointerGlobal;
  final Offset originStackCenter;
  final List<int>? originCell;
  final Set<String> ownBoardCells;

  Offset currentStackCenter;
  List<int>? snappedTarget;
  List<List<int>> previewCells = const [];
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
  });

  final PieceView piece;
  final Offset fromStackCenter;
  final Offset toStackCenter;
  final Set<String> hiddenBoardCells;
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Upward shift applied while dragging so the player's finger does not hide
  /// the piece or the board cells underneath it.
  static const double _fingerLift = 44;

  /// Short magnet radius (in board hex radii) to snap to the nearest valid
  /// neighboring cell when slightly off-center.
  static const double _magnetRadiusFactor = 1.45;

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _boardKey = GlobalKey();
  final GlobalKey _trayKey = GlobalKey();
  final Map<int, GlobalKey> _slotKeys = {};
  final ScrollController _trayScroll = ScrollController();

  late final AnimationController _returnController;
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
            if (status == AnimationStatus.completed && mounted) {
              setState(() => _returning = null);
            }
          });
    widget.viewModel.addListener(_redraw);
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
    await showHowToPlay(context, howTo);
    _pauseMenuOpen = false;
    widget.onHowToShown?.call();
    if (!mounted) {
      return;
    }
    vm.resume();
  }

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
    _trayScroll.dispose();
    widget.viewModel.removeListener(_redraw);
    super.dispose();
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
    var choice = await showPauseMenu(context);
    while (choice == PauseChoice.howToPlay || choice == PauseChoice.settings) {
      if (!mounted) {
        _pauseMenuOpen = false;
        return;
      }
      if (choice == PauseChoice.howToPlay) {
        final howTo = widget.howTo;
        if (howTo != null) {
          await showHowToPlay(context, howTo);
        }
      } else {
        widget.onOpenSettings?.call();
      }
      if (!mounted) {
        _pauseMenuOpen = false;
        return;
      }
      choice = await showPauseMenu(context);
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

  Future<void> _retry() async {
    _cancelDrag();
    await widget.viewModel.retry();
    if (!mounted) {
      return;
    }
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

  void _cancelDrag() {
    _returnController.stop();
    _drag = null;
    _returning = null;
  }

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

  Offset _stackToGlobal(Offset stack) {
    final stackBox = _boxOf(_stackKey);
    return stackBox == null ? stack : stackBox.localToGlobal(stack);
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

  void _startTrayDrag(PieceView piece, Offset pointerGlobal, SessionView view) {
    if (view.phase != PhaseKind.playing ||
        !_picksPieces(view) ||
        piece.isPlaced) {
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
      currentStackCenter: _globalToStack(pointerGlobal),
    );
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
    if (view.phase != PhaseKind.playing) {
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
    final moved = (pointerGlobal - drag.startPointerGlobal).distance;
    final ramp = (moved / 20.0).clamp(0.0, 1.0);
    final baseGlobal = drag.fromBoard
        ? Offset.lerp(
            _stackToGlobal(drag.originStackCenter),
            pointerGlobal,
            ramp,
          )!
        : pointerGlobal;
    final visualGlobal = baseGlobal.translate(0, -_fingerLift * ramp);
    drag.currentStackCenter = _globalToStack(visualGlobal);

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
      ..fits = false
      ..isOutsideBoard = false
      ..isSameOrigin = false;
  }

  Future<void> _endDrag() async {
    final drag = _drag;
    if (drag == null) {
      return;
    }
    setState(() => _drag = null);

    if (!drag.fromBoard) {
      if (drag.fits && drag.snappedTarget != null) {
        final slot = drag.piece.slot;
        await widget.viewModel.apply(
          PlayerIntent.drop(slot, drag.snappedTarget!),
        );
        if (mounted) {
          setState(() => _selectedSlot = null);
        }
        return;
      }
      _animateReturn(
        piece: drag.piece,
        from: drag.currentStackCenter,
        to: _slotCenterInStack(drag.piece.slot) ?? drag.originStackCenter,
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
      await widget.viewModel.apply(
        PlayerIntent.drop(drag.piece.slot, drag.snappedTarget!),
      );
      return;
    }
    _animateReturn(
      piece: drag.piece,
      from: drag.currentStackCenter,
      to: drag.originStackCenter,
      hiddenBoardCells: drag.ownBoardCells,
    );
  }

  void _animateReturn({
    required PieceView piece,
    required Offset from,
    required Offset to,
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
      );
    });
    unawaited(_returnController.forward(from: 0));
  }

  Future<void> _onCell(List<int> cell, SessionView view) async {
    if (view.phase != PhaseKind.playing) {
      return;
    }
    if (view.trayUse == TrayUse.given) {
      await widget.viewModel.apply(PlayerIntent.tap(cell));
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
      final beforeFree = view.tray.where((p) => !p.isPlaced).length;
      await widget.viewModel.apply(PlayerIntent.drop(slot, cell));
      final after = widget.viewModel.view;
      if (mounted && after != null) {
        final afterFree = after.tray.where((p) => !p.isPlaced).length;
        final stillFree = after.tray.any((p) => p.slot == slot && !p.isPlaced);
        if (afterFree != beforeFree || !stillFree) {
          setState(() => _selectedSlot = null);
        }
      }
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
    if (view.phase != PhaseKind.playing) {
      return;
    }
    await widget.viewModel.apply(PlayerIntent.swipe(direction));
  }

  String _title(AppStrings strings) {
    final name = strings.text(widget.nameKey);
    final level = _levelNumber;
    if (level == null) {
      return name;
    }
    return '$name · ${strings.text('levelNumber', {'level': level})}';
  }

  BoardView _presentedBoard(BoardView board) {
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
      child: Scaffold(
        key: ScreenKeys.gameEntry,
        appBar: AppBar(
          title: Text(_title(strings)),
          actions: [
            if (widget.howTo case final howTo?) HowToPlayButton(howTo),
            if (view != null && view.phase == PhaseKind.playing)
              IconButton(
                key: ScreenKeys.pauseButton,
                tooltip: strings.text('actionPause'),
                onPressed: _pause,
                icon: const Icon(Icons.pause),
              ),
          ],
        ),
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
    final showTimer =
        (widget.howTo?.stopsClock ?? false) || view.elapsedSeconds > 0;
    final showControls =
        view.phase == PhaseKind.playing &&
        (view.canUndo ||
            view.canRedo ||
            (_picksPieces(view) && tray.any((p) => !p.isPlaced)));
    final noticeKey = widget.viewModel.noticeKey;
    final showRotateButtons = view.trayUse == TrayUse.pickAndRotate;
    final hint = view.hintKeys.map(strings.text).join(' · ');

    final activeDrag = _drag;
    final returning = _returning;
    PieceView? floatingPiece;
    Offset? floatingCenter;
    if (activeDrag != null) {
      floatingPiece = activeDrag.piece;
      floatingCenter = activeDrag.currentStackCenter;
    } else if (returning != null) {
      floatingPiece = returning.piece;
      final t = OnixMotion.easeOutCubic.transform(_returnController.value);
      floatingCenter = Offset.lerp(
        returning.fromStackCenter,
        returning.toStackCenter,
        t,
      );
    }

    final liftedTraySlot = activeDrag != null && !activeDrag.fromBoard
        ? activeDrag.piece.slot
        : (returning != null && returning.hiddenBoardCells.isEmpty
              ? returning.piece.slot
              : null);

    return SafeArea(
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
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 24,
                    runSpacing: 8,
                    children: [
                      for (final stat in view.stats)
                        _Stat(strings.text(stat.labelKey), stat.value),
                      if (showTimer)
                        _Stat(
                          strings.text('statTime'),
                          _clock(math.max(_shownSeconds, view.elapsedSeconds)),
                        ),
                    ],
                  ),
                ),
                if (showControls)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        key: ScreenKeys.undoButton,
                        tooltip: strings.text('actionUndo'),
                        onPressed: view.canUndo ? widget.viewModel.undo : null,
                        icon: const Icon(Icons.undo),
                      ),
                      IconButton(
                        key: ScreenKeys.redoButton,
                        tooltip: strings.text('actionRedo'),
                        onPressed: view.canRedo ? widget.viewModel.redo : null,
                        icon: const Icon(Icons.redo),
                      ),
                      if (selected != null && showRotateButtons)
                        IconButton(
                          key: ScreenKeys.rotateButton,
                          tooltip: strings.text('actionRotate'),
                          onPressed: () => unawaited(
                            widget.viewModel.apply(
                              PlayerIntent.rotate(selected),
                            ),
                          ),
                          icon: const Icon(Icons.rotate_right),
                        ),
                    ],
                  ),
                if (noticeKey.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Material(
                      key: ScreenKeys.noticeBanner,
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: widget.viewModel.clearNotice,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(
                            strings.text(
                              noticeKey,
                              widget.viewModel.noticeArgs,
                            ),
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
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
                      : _BoardArea(
                          renderer: widget.renderer,
                          boardKey: _boardKey,
                          board: _presentedBoard(view.board),
                          boardHidden: view.boardHidden,
                          previewCells: activeDrag?.previewCells ?? const [],
                          previewValid: activeDrag?.fits ?? false,
                          palette: palette,
                          symbols: widget.symbols,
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
                if (view.phase == PhaseKind.won || view.phase == PhaseKind.lost)
                  _ResultPanel(
                    won: view.phase == PhaseKind.won,
                    result: widget.viewModel.lastResult,
                    isLevelGame: _levelNumber != null,
                    onNext: () => unawaited(_playNextLevel()),
                    onRetry: () => unawaited(_retry()),
                    onLeave: () => unawaited(_leaveAndPop()),
                  )
                else if (view.trayUse == TrayUse.given && tray.isNotEmpty)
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
                  CustomPaint(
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
                                        showRotateButtons: showRotateButtons,
                                        rotateTooltip: strings.text(
                                          'actionRotate',
                                        ),
                                        scrollController: _trayScroll,
                                        onTap: tray[i].isPlaced
                                            ? null
                                            : () => _onTrayPiece(tray[i], view),
                                        onRotateLeft: tray[i].canRotate
                                            ? () => unawaited(
                                                widget.viewModel.apply(
                                                  PlayerIntent.rotate(
                                                    tray[i].slot,
                                                    -1,
                                                  ),
                                                ),
                                              )
                                            : null,
                                        onRotateRight: tray[i].canRotate
                                            ? () => unawaited(
                                                widget.viewModel.apply(
                                                  PlayerIntent.rotate(
                                                    tray[i].slot,
                                                  ),
                                                ),
                                              )
                                            : null,
                                        onDragStart: (global) => _startTrayDrag(
                                          tray[i],
                                          global,
                                          view,
                                        ),
                                        onDragUpdate: (global) =>
                                            _updateDrag(global, view),
                                        onDragEnd: () => unawaited(_endDrag()),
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
                symbols: widget.symbols,
              ),
          ],
        ),
      ),
    );
  }

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// The end-of-game panel: title, stars or new-record badge, and next actions
/// (mockups 09, 10, 12, 13, FR-06, FR-07, FR-08).
class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.won,
    required this.result,
    required this.isLevelGame,
    required this.onNext,
    required this.onRetry,
    required this.onLeave,
  });

  final bool won;
  final MoveResult? result;
  final bool isLevelGame;
  final VoidCallback onNext;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stars = result?.stats['stars'] ?? 0;
    final hasNext = won && (result?.hasNextLevel ?? false);
    final isNewBest = result?.isNewBest ?? false;

    return Card(
      key: ScreenKeys.resultPanel,
      margin: const EdgeInsets.all(16),
      color: colors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.text(
                won
                    ? 'victoryLevel'
                    : (isLevelGame ? 'defeatBoardFull' : 'stampGameOver'),
              ),
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            if (isNewBest)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Chip(label: Text(strings.text('newRecord'))),
              ),
            if (won && stars > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 3; i++)
                      Icon(
                        i <= stars ? Icons.star : Icons.star_border,
                        size: 40,
                        color: i <= stars ? colors.primary : colors.outline,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            if (hasNext)
              FilledButton(
                key: ScreenKeys.nextLevel,
                onPressed: onNext,
                child: Text(strings.text('actionNextLevel')),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  key: ScreenKeys.retryLevel,
                  onPressed: onRetry,
                  child: Text(
                    strings.text(
                      isLevelGame
                          ? (won ? 'actionRetry' : 'actionRetryLevel')
                          : 'actionPlayAgain',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: onLeave,
                  child: Text(
                    strings.text(
                      isLevelGame
                          ? (won && !hasNext
                                ? 'actionSeeLevels'
                                : 'actionLevels')
                          : 'actionHome',
                    ),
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

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        Text(
          value,
          style: OnixType.hudFigure.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

/// The board, scaled to the space it gets, handling cell taps, placed-piece
/// relocation drags, and 6-direction swipes (ADR-0004, FIT-8).
class _BoardArea extends StatefulWidget {
  const _BoardArea({
    required this.renderer,
    required this.boardKey,
    required this.board,
    required this.boardHidden,
    required this.previewCells,
    required this.previewValid,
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
    required this.palette,
    required this.symbols,
  });

  final IBoardRenderer renderer;
  final BoardView board;
  final bool boardHidden;
  final List<List<int>> previewCells;
  final bool previewValid;
  final Map<String, Color> palette;
  final bool symbols;

  @override
  void paint(Canvas canvas, Size size) {
    if (!boardHidden) {
      renderer.paint(canvas, board, palette, symbols);
      if (previewCells.isNotEmpty) {
        renderer.paintPreview(canvas, previewCells, previewValid, palette);
      }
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
    required this.showRotateButtons,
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
  final bool showRotateButtons;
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
    final cells = math.max(1, widget.piece.cells.length);
    final hexSize = 13.0 / math.sqrt(cells.toDouble()) + 5.5;
    final opacity = widget.piece.isPlaced
        ? 0.3
        : (widget.liftedFromTray ? 0.25 : 1.0);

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
                child: CustomPaint(
                  painter: _PiecePainter(
                    widget.renderer.sized(hexSize),
                    widget.piece,
                    widget.palette,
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
  _PiecePainter(this.renderer, this.piece, this.palette);

  final IBoardRenderer renderer;
  final PieceView piece;
  final Map<String, Color> palette;

  @override
  void paint(Canvas canvas, Size size) =>
      renderer.paintPiece(canvas, piece, size.center(Offset.zero), palette);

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
