import 'dart:async';
import 'dart:math' as math;

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/pause_menu.dart';
import '../l10n/app_strings.dart';
import '../rendering/board_palette.dart';
import '../rendering/hex_board_renderer.dart';
import '../screen_keys.dart';

/// The unified game screen for every registered variant (FR-03 to FR-08,
/// FR-16, FR-17, C-20, C-22).
///
/// It renders the neutral [SessionView], turns taps, tray picks and
/// 6-direction swipes into [PlayerIntent]s, and never branches on a variant
/// type.
class GameScreen extends StatefulWidget {
  /// Creates the game screen backed by [viewModel].
  const GameScreen({
    required this.viewModel,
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

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  Timer? _ticker;
  final Stopwatch _displayClock = Stopwatch();
  int? _selectedSlot;
  int? _levelNumber;
  int _baseSeconds = 0;
  int _shownSeconds = 0;
  bool _pauseMenuOpen = false;
  bool _backgroundPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _levelNumber = widget.levelNumber;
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
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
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
    await widget.viewModel.leave();
    if (mounted) {
      Navigator.of(context).pop();
    }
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
    if (covered) {
      await widget.viewModel.apply(PlayerIntent.lift(cell));
      return;
    }
    final slot = _pickedSlot(view.tray);
    if (slot != null) {
      final beforeCount = view.tray.length;
      await widget.viewModel.apply(PlayerIntent.drop(slot, cell));
      final after = widget.viewModel.view;
      if (mounted &&
          after != null &&
          (after.tray.length != beforeCount ||
              !after.tray.any((p) => p.slot == slot))) {
        setState(() => _selectedSlot = null);
      }
    }
  }

  /// The tray piece a tap on the board places: the one the player picked,
  /// or the only one left, so the last piece needs no extra tap.
  int? _pickedSlot(List<PieceView> tray) {
    if (tray.any((p) => p.slot == _selectedSlot)) {
      return _selectedSlot;
    }
    return tray.length == 1 ? tray.single.slot : null;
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

  /// Whether the player picks tray pieces before dropping them.
  static bool _picksPieces(SessionView view) =>
      view.trayUse == TrayUse.pick || view.trayUse == TrayUse.pickAndRotate;

  void _onTrayPiece(PieceView piece, SessionView view) {
    if (_pickedSlot(view.tray) != piece.slot) {
      setState(() => _selectedSlot = piece.slot);
    } else if (view.trayUse == TrayUse.pickAndRotate) {
      unawaited(widget.viewModel.apply(PlayerIntent.rotate(piece.slot)));
    }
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
            (_picksPieces(view) && tray.isNotEmpty));
    final noticeKey = widget.viewModel.noticeKey;
    final hint = view.hintKeys.map(strings.text).join(' · ');

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                if (selected != null && view.trayUse == TrayUse.pickAndRotate)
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
          if (noticeKey.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                      strings.text(noticeKey, widget.viewModel.noticeArgs),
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
                    view: view,
                    palette: palette,
                    symbols: widget.symbols,
                    onCell: (cell) => unawaited(_onCell(cell, view)),
                    onSwipe: (dir) => unawaited(_onSwipe(dir, view)),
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
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  for (final piece in tray)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: _PieceTile(
                        piece: piece,
                        palette: palette,
                        selected: true,
                        onTap: null,
                      ),
                    ),
                  Expanded(
                    child: Text(hint, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            )
          else if (_picksPieces(view) && tray.isNotEmpty)
            SizedBox(
              height: 112,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                children: [
                  for (final piece in tray)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _PieceTile(
                        piece: piece,
                        palette: palette,
                        selected: piece.slot == selected,
                        onTap: () => _onTrayPiece(piece, view),
                      ),
                    ),
                ],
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
        Text(label.toUpperCase(), style: theme.textTheme.labelMedium),
        Text(value, style: theme.textTheme.headlineSmall),
      ],
    );
  }
}

/// The board, scaled to the space it gets, handling both cell taps and
/// 6-direction swipes (ADR-0004).
class _BoardArea extends StatefulWidget {
  const _BoardArea({
    required this.view,
    required this.palette,
    required this.symbols,
    required this.onCell,
    required this.onSwipe,
  });

  final SessionView view;
  final Map<String, Color> palette;
  final bool symbols;
  final void Function(List<int> cell) onCell;
  final void Function(int direction) onSwipe;

  @override
  State<_BoardArea> createState() => _BoardAreaState();
}

class _BoardAreaState extends State<_BoardArea> {
  Offset _panDelta = Offset.zero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final renderer = _fit(widget.view.board, constraints.biggest);
      return GestureDetector(
        key: ScreenKeys.board,
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          if (renderer.hitsCell(details.localPosition, widget.view.board)) {
            widget.onCell(
              renderer.cellAt(details.localPosition, widget.view.board),
            );
          }
        },
        onPanStart: (_) => _panDelta = Offset.zero,
        onPanUpdate: (details) => _panDelta += details.delta,
        onPanEnd: (_) {
          if (renderer.isSwipe(_panDelta)) {
            widget.onSwipe(renderer.directionOf(_panDelta));
          }
          _panDelta = Offset.zero;
        },
        child: CustomPaint(
          size: constraints.biggest,
          painter: _BoardPainter(
            renderer,
            widget.view,
            widget.palette,
            widget.symbols,
          ),
        ),
      );
    },
  );

  /// A renderer whose hexagons make the whole board fit [space].
  static HexBoardRenderer _fit(BoardView board, Size space) {
    final unit = HexBoardRenderer(1, Offset.zero);
    var minX = double.infinity;
    var maxX = -double.infinity;
    var minY = double.infinity;
    var maxY = -double.infinity;
    for (final cell in board.cells) {
      final c = unit.centreOf(cell.position);
      minX = math.min(minX, c.dx);
      maxX = math.max(maxX, c.dx);
      minY = math.min(minY, c.dy);
      maxY = math.max(maxY, c.dy);
    }
    if (board.cells.isEmpty) {
      return HexBoardRenderer(1, Offset.zero);
    }
    final width = maxX - minX + math.sqrt(3);
    final height = maxY - minY + 2.4;
    final size = math.min(space.width / width, space.height / height) * 0.95;
    final origin = Offset(
      space.width / 2 - (minX + maxX) / 2 * size,
      space.height / 2 - (minY + maxY) / 2 * size,
    );
    return HexBoardRenderer(size, origin);
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.renderer, this.view, this.palette, this.symbols);

  final HexBoardRenderer renderer;
  final SessionView view;
  final Map<String, Color> palette;
  final bool symbols;

  @override
  void paint(Canvas canvas, Size size) {
    if (!view.boardHidden) {
      renderer.paint(canvas, view.board, palette, symbols);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) => true;
}

/// One tray piece; a tap picks it, a second tap turns it.
class _PieceTile extends StatelessWidget {
  const _PieceTile({
    required this.piece,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final PieceView piece;
  final Map<String, Color> palette;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cells = math.max(1, piece.cells.length);
    final size = 14.0 / math.sqrt(cells.toDouble()) + 6;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? colors.secondary : colors.outline,
          width: selected ? 3 : 1,
        ),
      ),
      child: InkWell(
        key: ValueKey<String>('tray.${piece.slot}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 88,
          height: 88,
          child: CustomPaint(
            painter: _PiecePainter(
              HexBoardRenderer(size, Offset.zero),
              piece,
              palette,
            ),
          ),
        ),
      ),
    );
  }
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.renderer, this.piece, this.palette);

  final HexBoardRenderer renderer;
  final PieceView piece;
  final Map<String, Color> palette;

  @override
  void paint(Canvas canvas, Size size) =>
      renderer.paintPiece(canvas, piece, size.center(Offset.zero), palette);

  @override
  bool shouldRepaint(_PiecePainter oldDelegate) => true;
}
