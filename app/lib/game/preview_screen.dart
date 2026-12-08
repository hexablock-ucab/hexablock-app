import 'dart:async';
import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/pause_menu.dart';
import '../l10n/app_strings.dart';
import '../rendering/board_palette.dart';
import '../rendering/hex_board_renderer.dart';
import '../screen_keys.dart';
import 'preview_game.dart';

/// The game screen of a level game (Hexa Fit, Hexa Sort) until the generic
/// game screen of E2 arrives (mockups 06 and 07).
///
/// It draws the neutral view, turns taps into intents and never names a
/// variant: a given piece plays by tapping an empty cell (`TrayUse.given`);
/// otherwise the player picks a piece, then a cell, and a tap on a covered
/// cell lifts its piece.
class PreviewScreen extends StatefulWidget {
  /// The screen of the game [open] starts; [nameKey] is its title.
  const PreviewScreen({
    required this.nameKey,
    required this.level,
    required this.levelCount,
    required this.open,
    required this.onNextLevel,
    required this.symbols,
    required this.howTo,
    super.key,
  });

  /// How the game is played; the pause menu opens it (FR-17).
  final HowToPlay? howTo;

  /// The translation key of the game's name.
  final String nameKey;

  /// The number of the level played.
  final int level;

  /// How many levels the game has.
  final int levelCount;

  /// Starts level [level] of the game.
  final Future<PreviewGame> Function(int level) open;

  /// Opens the level after this one.
  final void Function(int level) onNextLevel;

  /// Whether tiles show a symbol besides their color (FR-18).
  final bool symbols;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  PreviewGame? _game;
  Timer? _ticker;
  int? _selectedSlot;
  int _shownSeconds = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final game = await widget.open(widget.level);
    if (!mounted) {
      return;
    }
    _game?.removeListener(_redraw);
    game.addListener(_redraw);
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    setState(() {
      _game = game;
      _selectedSlot = null;
      _shownSeconds = 0;
    });
  }

  Future<void> _pause() async {
    final game = _game!;
    game.pause();
    var choice = await showPauseMenu(context);
    while (choice == PauseChoice.howToPlay) {
      final howTo = widget.howTo;
      if (!mounted) {
        return;
      }
      if (howTo != null) {
        await showHowToPlay(context, howTo);
      }
      if (!mounted) {
        return;
      }
      choice = await showPauseMenu(context);
    }
    if (!mounted) {
      return;
    }
    switch (choice) {
      case PauseChoice.restart:
        await _start();
      case PauseChoice.quit:
        Navigator.of(context).pop();
      default:
        game.resume();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _game?.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  void _tick() {
    final seconds = _game?.view.elapsedSeconds ?? 0;
    if (seconds != _shownSeconds) {
      setState(() => _shownSeconds = seconds);
    }
  }

  void _onCell(List<int> cell, SessionView view) {
    final game = _game!;
    if (view.trayUse == TrayUse.given) {
      game.submit(PlayerIntent.tap(cell));
      return;
    }
    final covered = view.board.cells.any(
      (c) =>
          c.position[0] == cell[0] &&
          c.position[1] == cell[1] &&
          c.fills.isNotEmpty,
    );
    if (covered) {
      game.submit(PlayerIntent.lift(cell));
      return;
    }
    final slot = _selectedSlot;
    if (slot != null && game.submit(PlayerIntent.drop(slot, cell))) {
      setState(() => _selectedSlot = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final game = _game;
    return Scaffold(
      key: ScreenKeys.gameEntry,
      appBar: AppBar(
        title: Text(
          '${strings.text(widget.nameKey)} · '
          '${strings.text('levelNumber', {'level': widget.level})}',
        ),
        actions: [
          if (game != null && game.view.phase == PhaseKind.playing)
            IconButton(
              key: ScreenKeys.pauseButton,
              tooltip: strings.text('actionPause'),
              onPressed: _pause,
              icon: const Icon(Icons.pause),
            ),
        ],
      ),
      body: game == null
          ? const Center(child: CircularProgressIndicator())
          : _body(context, strings, game.view),
    );
  }

  Widget _body(BuildContext context, AppStrings strings, SessionView view) {
    final theme = Theme.of(context);
    final palette = BoardPalette.of(context);
    final tray = view.tray;
    final selected = tray.any((p) => p.slot == _selectedSlot)
        ? _selectedSlot
        : null;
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
                if (view.trayUse != TrayUse.given || view.elapsedSeconds > 0)
                  _Stat(strings.text('statTime'), _clock(view.elapsedSeconds)),
              ],
            ),
          ),
          if (view.trayUse != TrayUse.given)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: strings.text('actionUndo'),
                  onPressed: view.canUndo ? _game!.undo : null,
                  icon: const Icon(Icons.undo),
                ),
                IconButton(
                  tooltip: strings.text('actionRedo'),
                  onPressed: view.canRedo ? _game!.redo : null,
                  icon: const Icon(Icons.redo),
                ),
              ],
            ),
          Expanded(
            child: _BoardArea(
              view: view,
              palette: palette,
              symbols: widget.symbols,
              onCell: (cell) => _onCell(cell, view),
            ),
          ),
          if (view.phase == PhaseKind.won || view.phase == PhaseKind.lost)
            _ResultPanel(
              won: view.phase == PhaseKind.won,
              stars: _game!.starsEarned,
              hasNext: widget.level < widget.levelCount,
              onNext: () => widget.onNextLevel(widget.level + 1),
              onRetry: _start,
              onLevels: () => Navigator.of(context).pop(),
            )
          else if (view.trayUse == TrayUse.given)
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
                    child: Text(
                      view.hintKeys.map(strings.text).join(' · '),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            )
          else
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
                        onTap: () => setState(() {
                          if (_selectedSlot != piece.slot) {
                            _selectedSlot = piece.slot;
                          } else if (view.trayUse == TrayUse.pickAndRotate) {
                            _game!.submit(PlayerIntent.rotate(piece.slot));
                          }
                        }),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// The end of a level: the title, the stars of a win and what to do next
/// (mockups 09, 10, 12 and 13).
class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.won,
    required this.stars,
    required this.hasNext,
    required this.onNext,
    required this.onRetry,
    required this.onLevels,
  });

  final bool won;
  final int stars;
  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onRetry;
  final VoidCallback onLevels;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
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
              strings.text(won ? 'victoryLevel' : 'defeatBoardFull'),
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            if (won)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 3; i++)
                      Icon(
                        i <= stars ? Icons.star : Icons.star_border,
                        size: 40,
                        color: i <= stars ? colors.tertiary : colors.outline,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            if (won && hasNext)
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
                    strings.text(won ? 'actionRetry' : 'actionRetryLevel'),
                  ),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: onLevels,
                  child: Text(
                    strings.text(
                      won && !hasNext ? 'actionSeeLevels' : 'actionLevels',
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

/// The board, scaled to the space it gets.
class _BoardArea extends StatelessWidget {
  const _BoardArea({
    required this.view,
    required this.palette,
    required this.symbols,
    required this.onCell,
  });

  final SessionView view;
  final Map<String, Color> palette;
  final bool symbols;
  final void Function(List<int> cell) onCell;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final renderer = _fit(view.board, constraints.biggest);
      return GestureDetector(
        key: ScreenKeys.board,
        onTapUp: (details) {
          if (renderer.hitsCell(details.localPosition, view.board)) {
            onCell(renderer.cellAt(details.localPosition, view.board));
          }
        },
        child: CustomPaint(
          size: constraints.biggest,
          painter: _BoardPainter(renderer, view, palette, symbols),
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
