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
import '../platform/game_feedback.dart';
import '../rendering/board_palette.dart';
import '../rendering/board_renderer.dart';
import '../rendering/onix/onix_colors.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';
import 'defeat_message.dart';
import 'defeat_motion.dart';
import 'dragged_piece.dart';
import 'fit_motion.dart';
import 'game_hud.dart';
import 'game_stage.dart';
import 'held_figures.dart';
import 'hint_plan.dart';
import 'hud_clock.dart';
import 'idle_hint.dart';
import 'line_clear.dart';
import 'merge_slide.dart';
import 'motion_cue.dart';
import 'result_sheet.dart';
import 'seen_time.dart';
import 'stack_cascade.dart';
import 'stage_effects.dart';
import 'stage_layout.dart';
import 'stage_painter.dart';
import 'stage_shake.dart';
import 'tray_entry.dart';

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
    required this.feedback,
    required this.renderer,
    required this.topology,
    required this.gameId,
    required this.nameKey,
    required this.settings,
    this.levelId = '',
    this.levelNumber,
    this.continueSaved = false,
    this.howTo,
    this.defeat,
    this.showHowToFirst = false,
    this.onHowToShown,
    this.onOpenSettings,
    this.best = 0,
    this.framesRows = false,
    this.syncLook,
    this.syncChanges,
    super.key,
  });

  /// What this game says when it is lost; null for one that cannot be.
  final DefeatWords? defeat;

  /// The session view model wired by the composition root.
  final GameViewModel viewModel;

  /// What the player feels at each moment of the game.
  final GameFeedback feedback;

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

  /// Opens the settings from the pause; ends when they close, so the pause
  /// comes back after them.
  final Future<void> Function()? onOpenSettings;

  /// The best score stored for this game, for the HUD's best figure.
  final int best;

  /// Whether the rows a held piece would fill are framed (spec §7.1): the
  /// games that clear whole rows.
  final bool framesRows;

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
    required this.origin,
    required this.held,
    this.originScale = 1,
    this.originCell = const [],
    this.ownBoardCells = const {},
  });

  final PieceView piece;
  final bool fromBoard;

  /// The centre of the piece when the finger took it, on the stage.
  final Offset origin;
  final double originScale;

  /// The cell the finger took a placed piece by.
  final List<int> originCell;
  final Set<String> ownBoardCells;

  /// Where the held piece's centre goes once fully lifted: the finger,
  /// raised by the renderer's lift rise.
  Offset held;
  List<int>? snappedTarget;
  List<List<int>> previewCells = const [];
  List<List<int>> blockedCells = const [];
  List<List<List<int>>> filledRows = const [];
  bool fits = false;
  bool isOutsideBoard = true;
  bool isSameOrigin = false;
}

class _ReturningPiece {
  const _ReturningPiece({
    required this.piece,
    required this.from,
    required this.to,
    required this.hiddenBoardCells,
    this.fromScale = 1,
    this.toScale = 1,
    this.placing = false,
    this.squashes = false,
  });

  final PieceView piece;
  final Offset from;
  final Offset to;
  final Set<String> hiddenBoardCells;
  final double fromScale;
  final double toScale;

  /// Whether the piece is settling on its target rather than going back.
  final bool placing;

  /// Whether it lands like a stack: on its target at 60 % of the way,
  /// squashed to .96, then back to its size (spec §8, `arrastre.soltar`).
  final bool squashes;

  static const double _touches = .6;

  /// Where its centre is [e] of the way, already eased.
  Offset centreAt(double e) =>
      Offset.lerp(from, to, squashes ? math.min(1, e / _touches) : e)!;

  /// Its scale [e] of the way, already eased.
  double scaleAt(double e) {
    if (!squashes) {
      return fromScale + (toScale - fromScale) * e;
    }
    return e < _touches
        ? fromScale + (.96 - fromScale) * e / _touches
        : .96 +
              .04 *
                  OnixMotion.easeOutBack.transform(
                    ((e - _touches) / (1 - _touches)).clamp(0, 1),
                  );
  }
}

/// The end of a game, kept while its sheet closes over the next one.
typedef _Ending = ({ResultSummary summary, MoveResult result, int seconds});

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin, SeenTimeTickers, WidgetsBindingObserver {
  /// Short magnet radius (in board hex radii) to snap to the nearest valid
  /// neighboring cell when slightly off-center.
  static const double _magnetRadiusFactor = 1.45;

  /// The same for a stack, which has one cell (spec §7.2).
  static const double _stackMagnetFactor = 1.05;

  final GlobalKey _stageKey = GlobalKey();

  /// Where everything is on the stage, as of the last build.
  StageLayout? _layout;

  // The finger being followed, where it landed, whether it already moved
  // too far for a tap and whether it already swiped.
  int? _pointer;
  Offset _downAt = Offset.zero;
  bool _wandered = false;
  bool _swiped = false;

  // The layer of particles, orbs and «+N» over the screen (spec §5.6), and
  // the figures of the HUD the orbs go to.
  final GlobalKey _layerKey = GlobalKey();
  final Map<FigureShape, GlobalKey> _figureKeys = {
    FigureShape.goal: GlobalKey(),
    FigureShape.score: GlobalKey(),
  };
  late final StageEffects _effects = StageEffects(this);

  /// Shows a first move to a player who makes none (FR-70, spec §13).
  late final IdleHint _hint = IdleHint(this, _planHint);

  /// What the HUD still shows from before the move that plays, and the
  /// number of that move.
  final HeldFigures _figures = HeldFigures();
  int _move = 0;

  /// The effects of the move that plays. The session forgets them when
  /// something else happens, such as a pause.
  List<Effect> _effectsOfMove = const [];

  /// The points of the move that plays and how many tiles of it count.
  int _gained = 0;

  /// How long the score counts up to its next value.
  Duration _rollTime = OnixMotion.roll;

  /// The orbs of the move that plays: the refill and the end of the game
  /// wait for them in a game with a goal (spec §7.2).
  final List<Future<void>> _orbs = [];

  /// The board the player sees while a move is applied, until its animation
  /// starts: the session shows its result at once, and the move that ends a
  /// game is stored before it answers.
  BoardView? _kept;

  /// Whether the notice of a move waits for its animation.
  bool _noticeWaits = false;

  /// Counts the games played on this screen, so an animation that waits for
  /// another knows its game is over.
  int _game = 0;

  /// Whether a drop is still playing: no other piece is taken meanwhile
  /// (spec §7.1).
  bool _placing = false;

  /// The slots whose pieces stay while a drop plays; the ones the refill
  /// brings wait. Null when no drop plays.
  Set<int>? _staying;

  /// The slots whose pieces are coming in, in order, and how.
  List<int> _entering = const [];
  TrayEntry? _entry;
  late final AnimationController _entryController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The pieces an undo or a redo moves, by their slot (spec §7.4).
  Map<int, ({Offset from, Offset to, double fromScale, double toScale})>
  _flying = const {};
  late final AnimationController _flyController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: OnixMotion.undo,
  );

  /// How far the stage has appeared since the game opened (spec §6.4).
  late final AnimationController _stageController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: OnixMotion.screen,
  );

  late final AnimationController _returnController;
  late final AnimationController _liftController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: OnixMotion.lift,
  );
  late final AnimationController _hoverController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: OnixMotion.hover,
  );
  late final AnimationController _cascadeController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The Sort cascade being played after a drop (spec §7.2); null otherwise.
  StackCascade? _cascade;
  late final AnimationController _lineController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The Lines placement being played after a drop (spec §7.3); null
  /// otherwise.
  LineClear? _lineClear;
  late final AnimationController _labelController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  late final AnimationController _mergeController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// How far the board is into the shake of a swipe that moves nothing.
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: OnixMotion.shake,
    value: 1,
  );

  // How far the board has faded out for an undo (spec §7.5).
  late final AnimationController _fadeController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  late final AnimationController _turnController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: FitMotion.turnLength,
  );

  /// The tray piece turning (spec §7.4), or null.
  ({int slot, bool clockwise})? _turn;
  late final AnimationController _sheenController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: FitMotion.sheenLength,
  );

  /// The placed Fit piece the sheen crosses (spec §7.4), or null.
  ({List<List<int>> cells, String fill})? _sheen;
  late final AnimationController _waveController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The wave of a completed Fit figure (spec §7.4), or null.
  FitWave? _wave;

  /// Ends with the wave being played.
  Future<void> _waved = Future.value();

  /// The sequence of a lost game (spec §7.6).
  late final AnimationController _defeatController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  DefeatMotion _defeat = const DefeatMotion();
  late final AnimationController _waitController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final AnimationController _endingController = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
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
  final HudClock _clock = HudClock();
  int? _selectedSlot;
  int? _levelNumber;
  bool _pauseMenuOpen = false;
  bool _backgroundPaused = false;

  /// Where the held piece is, so a drag moves only the layers that show it.
  final ValueNotifier<Offset> _heldAt = ValueNotifier(Offset.zero);

  /// Everything that changes the moving layer of the stage between two
  /// builds of the screen: a tick paints that layer, and the rest of the
  /// screen stays as it is.
  late final Listenable _motion = Listenable.merge([
    _defeatController,
    _entryController,
    _flyController,
    _returnController,
    _liftController,
    _hoverController,
    _cascadeController,
    _lineController,
    _mergeController,
    _shakeController,
    _fadeController,
    _turnController,
    _sheenController,
    _waveController,
    _heldAt,
  ]);

  /// Whether the player is leaving the game, and what it showed last: the
  /// session is over before the screen has gone.
  bool _leaving = false;
  SessionView? _lastView;

  _ActiveDrag? _drag;
  _ReturningPiece? _returning;

  /// The slot where a returned piece fades in with reduced motion, or null.
  int? _fadingSlot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _levelNumber = widget.levelNumber;
    _returnController =
        AnimationController(
          vsync: this,
          animationBehavior: AnimationBehavior.preserve,
          duration: OnixMotion.back,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed &&
              mounted &&
              !(_returning?.placing ?? false)) {
            setState(() {
              _returning = null;
              _fadingSlot = null;
            });
          }
        });
    widget.viewModel.addListener(_redraw);
    widget.syncChanges?.addListener(_syncChanged);
    widget.settings.addListener(_syncChanged);
    unawaited(_open());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _effects.reduced = MediaQuery.disableAnimationsOf(context);
    _hint.reduced = _effects.reduced;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final view = widget.viewModel.view;
    // A browser only hides the app; a phone hides it and then pauses it.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _hint.pause();
      if (_drag != null) {
        setState(_cancelDrag);
      }
      if (view != null && view.phase == PhaseKind.playing) {
        _backgroundPaused = true;
        unawaited(widget.viewModel.pause());
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_backgroundPaused && !_pauseMenuOpen) {
        _backgroundPaused = false;
        widget.viewModel.resume();
      }
      if (!_pauseMenuOpen) {
        _hint.resume();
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
    _clock.open(widget.viewModel.view);
    _ticker ??= Timer.periodic(OnixMotion.clockTick, (_) => _tick());
    setState(() => _selectedSlot = null);
    unawaited(_stageController.forward());
    final howTo = widget.howTo;
    if (widget.showHowToFirst && howTo != null) {
      await _showHowToFirst(howTo);
    }
    // A game that continues had its moves before.
    if (mounted && !widget.continueSaved) {
      _hint.start();
    }
  }

  /// The move the idle hint shows now, or null while a sheet is open or
  /// something plays.
  HintPlan? _planHint() {
    final view = widget.viewModel.view;
    final layout = _layout;
    if (view == null ||
        layout == null ||
        view.phase != PhaseKind.playing ||
        _pauseMenuOpen ||
        _ending != null ||
        _drag != null ||
        _returning != null ||
        _resolving ||
        _mergeSlide != null ||
        _turn != null ||
        _entryController.isAnimating) {
      return null;
    }
    return view.trayUse == TrayUse.none
        ? HintPlan.ofSwipe(layout, view, moves: widget.viewModel.swipeMoves)
        : HintPlan.ofPiece(
            layout,
            view,
            widget.topology,
            fits: widget.viewModel.pieceFitsAt,
            framesRows: widget.framesRows,
          );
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
    if (_clock.isRunning) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _returnController.dispose();
    _liftController.dispose();
    _hoverController.dispose();
    _cascadeController.dispose();
    _lineController.dispose();
    _mergeController.dispose();
    _fadeController.dispose();
    _shakeController.dispose();
    _turnController.dispose();
    _sheenController.dispose();
    _waveController.dispose();
    _labelController.dispose();
    _defeatController.dispose();
    _waitController.dispose();
    _endingController.dispose();
    _entryController.dispose();
    _flyController.dispose();
    _stageController.dispose();
    _effects.dispose();
    _hint.dispose();
    _heldAt.dispose();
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
    if (widget.viewModel.lastEffects.any((e) => e.kind == 'move-applied')) {
      _hint.stop();
    }
    final view = widget.viewModel.view;
    if (view != null) {
      _clock.follow(view);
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
    _hint.pause();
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
        await widget.onOpenSettings?.call();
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
        _hint.resume();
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
    // Claimed now, so a second call while it plays does not open it twice.
    _ending = (summary: summary, result: result, seconds: _clock.seconds);
    if (lost) {
      await _playDefeat();
    } else if (!MediaQuery.disableAnimationsOf(context)) {
      await _wait(OnixMotion.winDelay);
    }
    if (!lost && mounted && _ending != null) {
      _feel(GameMoment.won);
    }
    if (mounted && _ending != null) {
      setState(() {});
      unawaited(_endingController.forward(from: 0));
    }
  }

  /// The board goes dark and says why (spec §7.6); the sound comes with the
  /// first tiles.
  Future<void> _playDefeat() async {
    final motion = DefeatMotion(
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    var heard = false;
    void hear() {
      final at = motion.length * _defeatController.value;
      if (!heard && at >= motion.darkensAt) {
        heard = true;
        _feel(GameMoment.lost);
      }
    }

    setState(() => _defeat = motion);
    _defeatController
      ..duration = motion.length
      ..addListener(hear);
    await _defeatController.forward(from: 0).orCancel.catchError((_) {});
    _defeatController.removeListener(hear);
  }

  /// A tap on a lost board goes to its sheet at once.
  void _skipDefeat() {
    if (_defeatController.isAnimating &&
        _defeat.skippableAt(_defeat.length * _defeatController.value)) {
      _defeatController.value = 1;
    }
  }

  /// Waits [time] on the ticker, so it stops with the screen.
  Future<void> _wait(Duration time) async {
    _waitController.duration = time;
    await _waitController.forward(from: 0).orCancel.catchError((_) {});
  }

  void _closeEnding() {
    _defeatController.value = 0;
    if (_ending == null) {
      return;
    }
    _endingController.reverse().whenCompleteOrCancel(() {
      if (mounted) {
        setState(() => _ending = null);
      }
    });
  }

  /// The best score the player has: the one known when the game opened, or a
  /// better one of the games that ended since.
  int get _best => math.max(widget.best, widget.viewModel.bestReached);

  Future<void> _retry() async {
    _cancelDrag();
    await widget.viewModel.retry();
    if (!mounted) {
      return;
    }
    _closeEnding();
    _clearMotion();
    _clock.open(widget.viewModel.view);
    setState(() => _selectedSlot = null);
  }

  Future<void> _playNextLevel() async {
    _cancelDrag();
    final started = await widget.viewModel.playNextLevel();
    if (!mounted || !started) {
      return;
    }
    _closeEnding();
    _clearMotion();
    _syncLevelNumber();
    _clock.open(widget.viewModel.view);
    setState(() => _selectedSlot = null);
  }

  Future<void> _leaveAndPop() async {
    if (_leaving) {
      return;
    }
    _cancelDrag();
    setState(() => _leaving = true);
    await widget.viewModel.leave();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _cancelDrag() {
    _returnController.stop();
    _pointer = null;
    _drag = null;
    _returning = null;
    _fadingSlot = null;
    _hoverKey = '';
  }

  /// Ends every animation of the game before, whose board is gone.
  void _clearMotion() {
    _game++;
    for (final controller in [
      _cascadeController,
      _lineController,
      _labelController,
      _mergeController,
      _turnController,
      _sheenController,
      _waveController,
      _entryController,
      _flyController,
    ]) {
      controller.stop();
    }
    _effects.clear();
    _figures.clear();
    _orbs.clear();
    _noticeWaits = false;
    _kept = null;
    _fadeController.value = 0;
    _placing = false;
    _staying = null;
    _entry = null;
    _entering = const [];
    _flying = const {};
    _cascade = null;
    _lineClear = null;
    _label = null;
    _mergeSlide = null;
    _turn = null;
    _sheen = null;
    _wave = null;
    _waved = Future.value();
    _hint.start();
  }

  /// How far the held piece has risen, eased (specification §7.1).
  double get _lift => OnixMotion.easeOutCubic.transform(_liftController.value);

  Offset _onStage(Offset global) {
    final render = _stageKey.currentContext?.findRenderObject();
    return render is RenderBox && render.hasSize
        ? render.globalToLocal(global)
        : global;
  }

  /// The scale of a tray piece against the board's.
  static double _trayScale(StageLayout layout) =>
      layout.trayCell / layout.board.cellSize;

  static String _cellKey(List<int> cell) => '${cell[0]},${cell[1]}';

  /// Whether the last drop or undo is still playing.
  bool get _resolving => _placing || _flying.isNotEmpty;

  void _onSlotDown(int slot, PointerDownEvent event) {
    if (_pointer != null) {
      return;
    }
    _follow(event);
    final view = widget.viewModel.view;
    final piece = view?.tray.where((p) => p.slot == slot).firstOrNull;
    if (view != null && piece != null) {
      _startTrayDrag(piece, event.position, view);
    }
  }

  void _onBoardDown(PointerDownEvent event) {
    if (_pointer != null) {
      return;
    }
    _follow(event);
    final view = widget.viewModel.view;
    final layout = _layout;
    if (view == null || layout == null) {
      return;
    }
    final at = _onStage(event.position);
    if (layout.board.hitsCell(at, view.board)) {
      _tryStartBoardPieceDrag(
        layout.board.cellAt(at, view.board),
        event.position,
        view,
      );
    }
  }

  void _follow(PointerDownEvent event) {
    _pointer = event.pointer;
    _downAt = event.position;
    _wandered = false;
    _swiped = false;
  }

  void _onPointerMove(PointerMoveEvent event) {
    final view = widget.viewModel.view;
    if (event.pointer != _pointer || view == null) {
      return;
    }
    final way = event.position - _downAt;
    _wandered = _wandered || way.distance > kTouchSlop;
    if (_drag != null) {
      _updateDrag(event.position, view);
      return;
    }
    final board = _layout?.board;
    if (!_swiped && board != null && board.isSwipe(way)) {
      _swiped = true;
      unawaited(_onSwipe(board.directionOf(way), view));
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    _pointer = null;
    final view = widget.viewModel.view;
    if (view == null) {
      return;
    }
    if (_drag != null) {
      if (_wandered) {
        unawaited(_endDrag());
      } else {
        _tapHeld(view);
      }
      return;
    }
    final board = _layout?.board;
    final at = _onStage(event.position);
    if (!_wandered && board != null && board.hitsCell(at, view.board)) {
      unawaited(_onCell(board.cellAt(at, view.board), view));
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    // A touch the system takes (a call, a system gesture) drops and removes
    // nothing.
    if (event.pointer == _pointer) {
      setState(_cancelDrag);
    }
  }

  /// A touch that lifted a piece and let it go where it was: from the tray
  /// it picks the piece, from the board it takes the piece back.
  void _tapHeld(SessionView view) {
    final drag = _drag!;
    if (drag.fromBoard) {
      unawaited(_endDrag(takesBack: true));
      return;
    }
    final turns =
        _pickedSlot(view.tray) == drag.piece.slot && drag.piece.canRotate;
    if (turns) {
      setState(() => _drag = null);
    } else {
      unawaited(_endDrag(goesBack: true));
    }
    _onTrayPiece(drag.piece, view);
  }

  void _startTrayDrag(PieceView piece, Offset pointerGlobal, SessionView view) {
    final layout = _layout;
    if (view.phase != PhaseKind.playing ||
        !_picksPieces(view) ||
        piece.isPlaced ||
        _resolving ||
        layout == null ||
        piece.slot >= layout.slots.length) {
      return;
    }
    _returnController.stop();
    _returning = null;
    _fadingSlot = null;
    final origin = layout.slots[piece.slot].centre;
    _hold(
      _ActiveDrag(
        piece: piece,
        fromBoard: false,
        origin: origin,
        originScale: _trayScale(layout),
        held: origin,
      ),
      pointerGlobal,
      view,
    );
  }

  void _hold(_ActiveDrag drag, Offset pointerGlobal, SessionView view) {
    _hoverKey = '';
    _feel(drag.fromBoard ? GameMoment.take : GameMoment.lift);
    if (MediaQuery.disableAnimationsOf(context)) {
      _liftController.value = 1;
    } else {
      unawaited(_liftController.forward(from: 0));
    }
    _updateHover(drag, pointerGlobal, view);
    setState(() => _drag = drag);
  }

  void _tryStartBoardPieceDrag(
    List<int> startCell,
    Offset pointerGlobal,
    SessionView view,
  ) {
    final layout = _layout;
    if (view.phase != PhaseKind.playing || _resolving || layout == null) {
      return;
    }
    final hit = view.board.cells.where(
      (c) => _same(c.position, startCell) && c.fills.isNotEmpty,
    );
    if (hit.isEmpty || !widget.viewModel.canLiftPieceAt(startCell)) {
      return;
    }
    final fill = hit.first.fills.last;
    final matched = view.tray
        .where((p) => p.isPlaced && p.fill == fill)
        .firstOrNull;
    if (matched == null) {
      return;
    }
    final own = _cellsOf(matched, view.board);
    final origin = layout.board.boundsOf(own).center;
    _returnController.stop();
    _returning = null;
    _fadingSlot = null;
    _hold(
      _ActiveDrag(
        piece: matched,
        fromBoard: true,
        origin: origin,
        held: origin,
        originCell: List<int>.unmodifiable(startCell),
        ownBoardCells: {for (final cell in own) _cellKey(cell)},
      ),
      pointerGlobal,
      view,
    );
  }

  /// The cells of [board] a placed [piece] covers.
  static List<List<int>> _cellsOf(PieceView piece, BoardView board) => [
    for (final cell in board.cells)
      if (cell.fills.isNotEmpty && cell.fills.last == piece.fill) cell.position,
  ];

  void _updateDrag(Offset pointerGlobal, SessionView view) {
    final drag = _drag;
    if (drag == null) {
      return;
    }
    _updateHover(drag, pointerGlobal, view);
    _heldAt.value = drag.held;
  }

  void _updateHover(_ActiveDrag drag, Offset pointerGlobal, SessionView view) {
    _measureHover(drag, _onStage(pointerGlobal), view);
    final key = drag.previewCells.isEmpty
        ? ''
        : '${drag.fits}${drag.snappedTarget}';
    if (key != _hoverKey) {
      _hoverKey = key;
      if (key.isNotEmpty) {
        unawaited(_hoverController.forward(from: 0));
        if (drag.fits && !drag.isSameOrigin) {
          _feel(GameMoment.target);
        }
      }
    }
  }

  void _measureHover(_ActiveDrag drag, Offset finger, SessionView view) {
    final layout = _layout;
    if (layout == null) {
      return;
    }
    final renderer = layout.board;
    // The piece is held liftRise above the finger, and its target is read
    // 0.9 R below its centre, so the silhouette shows under the held piece
    // (specification §7.1).
    drag
      ..held = finger.translate(0, -renderer.liftRise)
      ..snappedTarget = null
      ..previewCells = const []
      ..blockedCells = const []
      ..filledRows = const []
      ..fits = false
      ..isOutsideBoard = true
      ..isSameOrigin = false;
    final middleCell = dropMiddleCell(widget.topology, drag.piece.cells);
    final drawnMiddle =
        drag.held.translate(0, renderer.cellSize * OnixMotion.liftElev) +
        renderer.pieceCellOffset(drag.piece, middleCell);
    final rawTarget = renderer.cellAt(drawnMiddle, view.board);

    final onBoard = {for (final c in view.board.cells) _cellKey(c.position): c};

    List<List<int>> boardCellsFor(List<int> target) => [
      for (final pos in dropFootprint(
        widget.topology,
        drag.piece.cells,
        target,
      ))
        if (onBoard.containsKey(_cellKey(pos))) pos,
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

    // The cell under the piece or, within a short magnet, the closest of its
    // neighbors where it fits.
    var target = targetFits(rawTarget) ? rawTarget : null;
    if (target == null) {
      var best =
          renderer.cellSize *
          (renderer.stacks ? _stackMagnetFactor : _magnetRadiusFactor);
      for (final neighbor in widget.topology.neighborsOf(
        Coordinate(rawTarget),
      )) {
        final candidate = [
          for (var i = 0; i < neighbor.dimension; i++) neighbor.component(i),
        ];
        final distance = (renderer.centreOf(candidate) - drawnMiddle).distance;
        if (distance <= best && targetFits(candidate)) {
          best = distance;
          target = candidate;
        }
      }
    }
    if (target != null) {
      final cells = boardCellsFor(target);
      drag
        ..snappedTarget = target
        ..previewCells = cells
        ..filledRows = widget.framesRows
            ? LineClear.rowsFilledBy(cells, view.board, widget.topology)
            : const []
        ..fits = true
        ..isOutsideBoard = false
        ..isSameOrigin = sameAsOrigin(target);
      return;
    }

    // Over the tray, or a stack between cells: no mark (spec §7.1, §7.2).
    final tray = layout.trayBox;
    final overTray = tray != null && finger.dy >= tray.top;
    final covered = boardCellsFor(rawTarget);
    if (covered.isEmpty || overTray || renderer.stacks) {
      return;
    }
    drag
      ..snappedTarget = rawTarget
      ..previewCells = covered
      ..blockedCells = [
        for (final cell in covered)
          if (onBoard[_cellKey(cell)]!.fills.isNotEmpty &&
              !drag.ownBoardCells.contains(_cellKey(cell)))
            cell,
      ]
      ..isOutsideBoard = false;
  }

  /// Ends the drag where the piece is; [goesBack] returns it to its slot and
  /// [takesBack] takes it off the board, wherever it is held.
  Future<void> _endDrag({bool goesBack = false, bool takesBack = false}) async {
    final drag = _drag;
    final layout = _layout;
    if (drag == null || layout == null) {
      return;
    }
    final lift = _lift;
    final from = _heldCentre(drag, lift);
    final scale = _heldScale(drag, lift);
    _liftController.stop();
    _hoverKey = '';
    setState(() => _drag = null);
    final lands = drag.fits && !goesBack && !takesBack && !drag.isSameOrigin;
    if (!lands) {
      _feel(GameMoment.back);
    }

    if (!drag.fromBoard) {
      if (drag.fits && !goesBack) {
        await _place(drag, from, scale);
        return;
      }
      _animateReturn(
        piece: drag.piece,
        from: from,
        to: drag.origin,
        fromScale: scale,
        toScale: drag.originScale,
      );
      return;
    }

    // Dragged an already placed piece from the board (FIT-8).
    if (drag.isOutsideBoard || takesBack) {
      _animateReturn(
        piece: drag.piece,
        from: from,
        to: layout.slots[drag.piece.slot].centre,
        fromScale: scale,
        toScale: _trayScale(layout),
        hiddenBoardCells: drag.ownBoardCells,
      );
      await widget.viewModel.apply(PlayerIntent.lift(drag.originCell));
      return;
    }
    if (drag.fits && !drag.isSameOrigin) {
      await _place(drag, from, scale);
      return;
    }
    _animateReturn(
      piece: drag.piece,
      from: from,
      to: drag.origin,
      fromScale: scale,
      hiddenBoardCells: drag.ownBoardCells,
      toBoard: true,
    );
  }

  /// Drops the piece of [drag] on its target, from [centre] at [scale]: it
  /// settles, the move is applied and all it starts plays in turn, up to the
  /// result when it ends the game.
  Future<void> _place(_ActiveDrag drag, Offset centre, double scale) async {
    final view = widget.viewModel.view;
    if (view == null) {
      return;
    }
    final game = _game;
    final target = drag.snappedTarget!;
    final before = _boardWithStack(target, drag.piece);
    final placed = [...drag.previewCells];
    final withPiece = _boardWithPiece(placed, drag.piece);
    _placing = true;
    if (!await _settle(drag, centre, scale)) {
      _placing = false;
      return;
    }
    if (view.trayUse == TrayUse.pick) {
      _staying = {
        for (final piece in view.tray)
          if (piece.slot != drag.piece.slot) piece.slot,
      };
    }
    _holdFigures(view);
    _kept = widget.renderer.stacks ? before : withPiece;
    await widget.viewModel.apply(PlayerIntent.drop(drag.piece.slot, target));
    if (_isOver(game)) {
      return;
    }
    _kept = null;
    _returning = null;
    _feel(
      view.trayUse == TrayUse.pickAndRotate ? GameMoment.snap : GameMoment.drop,
    );
    _countGained(view);
    if (withPiece != null) {
      _givePlacedPoints(placed);
    }
    await _playCascade(before);
    await Future.wait(_orbs);
    if (_isOver(game)) {
      return;
    }
    _orbs.clear();
    if (withPiece == null) {
      _figures.release(_move);
    }
    await _playLineClear(withPiece, placed);
    if (_isOver(game)) {
      return;
    }
    _playFitSnap(placed, drag.piece.fill);
    await _playRefill();
    if (_isOver(game)) {
      return;
    }
    setState(() {
      _placing = false;
      _selectedSlot = null;
    });
    await _concludeOnceShown();
  }

  /// Keeps the figures of [view] on the HUD until the orbs of the next move
  /// arrive; a stack counts its move as soon as it lands.
  void _holdFigures(SessionView view) {
    final stacks = _layout?.board.stacks ?? false;
    if (view.trayUse != TrayUse.pickAndRotate) {
      _move = _figures.hold(view.stats, all: !stacks);
    }
  }

  static int _scoreOf(SessionView? view) =>
      int.tryParse(
        view?.stats
                .where((figure) => figure.shape == FigureShape.score)
                .firstOrNull
                ?.value ??
            '',
      ) ??
      0;

  /// Reads the effects of the move just applied and the points it gave over
  /// [before].
  void _countGained(SessionView before) {
    _effectsOfMove = widget.viewModel.lastEffects;
    _gained = _scoreOf(widget.viewModel.view) - _scoreOf(before);
  }

  int _amountOf(String kind) => _effectsOfMove
      .where((effect) => effect.kind == kind)
      .fold(0, (sum, effect) => sum + effect.amount);

  /// Floats the points of a piece just placed on [cells] and counts them;
  /// the rest of [_gained], if any, comes with the lines it completed.
  void _givePlacedPoints(List<List<int>> cells) {
    final layout = _layout;
    if (layout == null || cells.isEmpty || _gained <= 0) {
      return;
    }
    final clears = _amountOf(LineClear.clearKind) > 0;
    final points = clears ? math.min(cells.length, _gained) : _gained;
    _gained -= points;
    _effects.float(
      _onLayer(
        layout.board
            .boundsOf(cells)
            .center
            .translate(0, -layout.board.cellSize),
      ),
      '+$points',
      size: 15,
    );
    setState(() {
      _rollTime = OnixMotion.rollPlaced;
      if (clears) {
        _figures.add(_move, points: points);
      } else {
        _figures.release(_move);
      }
    });
  }

  /// A point of the stage on the effects layer.
  Offset _onLayer(Offset onStage) {
    final stage = _stageKey.currentContext?.findRenderObject();
    final layer = _layerKey.currentContext?.findRenderObject();
    return stage is RenderBox && layer is RenderBox
        ? layer.globalToLocal(stage.localToGlobal(onStage))
        : onStage;
  }

  /// Where the orbs go: the goal of the level, or the score.
  Offset? get _orbTarget {
    final layer = _layerKey.currentContext?.findRenderObject();
    for (final shape in const [FigureShape.goal, FigureShape.score]) {
      final figure = _figureKeys[shape]!.currentContext?.findRenderObject();
      if (figure is RenderBox && layer is RenderBox) {
        final at = layer.globalToLocal(figure.localToGlobal(Offset.zero));
        return at +
            Offset(
              math.min(figure.size.width, 60) / 2,
              figure.size.height * .62,
            );
      }
    }
    return null;
  }

  /// Sends an orb of [color] from [from], on the stage, to the HUD; [then]
  /// changes the figures when it arrives.
  Future<void> _sendOrb(
    Offset from,
    Color color,
    VoidCallback then, {
    Duration time = OnixMotion.orb,
  }) async {
    final game = _game;
    final to = _orbTarget;
    if (to != null) {
      await _effects.orb(_onLayer(from), to, color, time: time);
    }
    if (!_isOver(game)) {
      if (!_effects.reduced) {
        _feel(GameMoment.orb);
      }
      setState(() {
        _rollTime = OnixMotion.roll;
        then();
      });
    }
  }

  /// Plays a motion of [length] on [controller], giving each of its [cues]
  /// in its moment.
  Future<void> _playMotion(
    AnimationController controller,
    Duration length,
    List<MotionCue> cues,
  ) async {
    final track = CueTrack(cues);
    void give() => track.upTo(length * controller.value).forEach(_onCue);
    controller
      ..duration = length
      ..value = 0
      ..addListener(give);
    try {
      await controller.forward().orCancel;
    } on TickerCanceled {
      // The game it belonged to is over.
    } finally {
      controller.removeListener(give);
    }
  }

  /// What a moment of a motion gives off: particles where a tile leaves,
  /// and points that float and go to the HUD (spec §7.2, §7.3, §7.5).
  void _onCue(MotionCue cue) {
    final board = _layout?.board;
    if (board == null || !mounted) {
      return;
    }
    final palette = BoardPalette.of(context);
    final color = palette[cue.fill] ?? OnixColors.ivory;
    final move = _move;
    switch (cue.kind) {
      case CueKind.tileLeaves:
        final at = board.stackTileCentre(cue.cells.single, cue.level);
        _effects.burst(_onLayer(at), color);
        _feel(GameMoment.tileLeaves, step: cue.step, note: cue.step);
      case CueKind.cellLeaves:
        final at = board.centreOf(cue.cells.single);
        _effects.burst(
          _onLayer(at),
          color,
          count: 2,
          speed: 70,
          withIvory: false,
        );
      case CueKind.blockGone:
        _feel(GameMoment.blockGone);
        // Each block takes its share of the points of the move.
        final points =
            _gained * cue.amount ~/ _amountOf(StackCascade.removalKind);
        final at = board.stackTileCentre(cue.cells.single, cue.level);
        _effects.float(_onLayer(at.translate(0, -8)), '+$points');
        _orbs.add(
          _sendOrb(
            at,
            color,
            () => _figures.add(move, points: points, goals: 1),
          ),
        );
      case CueKind.linesGone:
        final at =
            cue.cells.fold(Offset.zero, (sum, c) => sum + board.centreOf(c)) /
            cue.cells.length.toDouble();
        _effects.float(
          _onLayer(at),
          '+$_gained',
          size: 19,
          color: OnixColors.gold,
        );
        unawaited(
          _sendOrb(
            at,
            palette[_orbOfLines] ?? OnixColors.ivory,
            () => _figures.release(move),
          ),
        );
      case CueKind.tileMerges:
        final great = cue.amount >= MergeSlide.great;
        _feel(
          great ? GameMoment.greatMerge : GameMoment.merge,
          note: cue.amount,
        );
        if (great) {
          _effects.sparks(
            _onLayer(
              board
                  .centreOf(cue.cells.single)
                  .translate(0, -board.cellSize * .2),
            ),
            board.cellSize,
            OnixColors.highlight(color),
          );
        }
      case CueKind.tilesMerged:
        _giveMergedPoints(cue, color, move);
      case CueKind.pieceEnters:
        if (cue.step == 0) {
          _feel(GameMoment.refill);
        }
        _feel(GameMoment.trayPiece, step: cue.step);
      case CueKind.tileLands:
        // The first tiles of a stack share the lowest note.
        _feel(GameMoment.tileLands, step: cue.step, note: cue.level - 3);
      case CueKind.linesStruck:
        final combo = cue.amount >= 2 || _streak > 1;
        _feel(combo ? GameMoment.combo : GameMoment.line, note: cue.amount);
      case CueKind.ringLeaves:
        _feel(GameMoment.ringLeaves, note: cue.step, streak: _streak);
      case CueKind.columnRises:
        _feel(GameMoment.columnRises, note: cue.step);
      case CueKind.tileSpawns:
        _feel(GameMoment.spawn);
    }
  }

  /// The tile color of the orb of a line clear, which may mix several: bone.
  static const String _orbOfLines = 'yellow';

  /// Floats the value of each merged tile and sends the orb of the greatest
  /// one (spec §7.5).
  void _giveMergedPoints(MotionCue cue, Color color, int move) {
    final board = _layout!.board;
    final labels = {
      for (final cell in widget.viewModel.view?.board.cells ?? <CellView>[])
        _cellKey(cell.position): cell.label,
    };
    for (final cell in cue.cells) {
      _effects.float(
        _onLayer(board.centreOf(cell).translate(0, -board.cellSize * .9)),
        '+${labels[_cellKey(cell)]}',
        size: 15,
      );
    }
    setState(() => _noticeWaits = false);
    if (_effectsOfMove.any((e) => e.kind == _goalKind)) {
      _feel(GameMoment.goal);
    }
    unawaited(
      _sendOrb(
        board.centreOf(cue.cells.last).translate(0, -board.cellSize * .3),
        color,
        () => _figures.release(move),
        time: OnixMotion.orbMerge,
      ),
    );
  }

  /// The effect of a move that reaches the target of the game.
  static const String _goalKind = 'target-reached';

  void _feel(GameMoment moment, {int step = 0, int note = 0, int streak = 1}) =>
      widget.feedback.give(moment, step: step, note: note, streak: streak);

  /// The streak the HUD shows, or 1 without one.
  int get _streak {
    final shown = widget.viewModel.view?.stats
        .where((stat) => stat.labelKey == 'hudStreak')
        .map((stat) => stat.value)
        .firstOrNull;
    return int.tryParse(shown?.replaceAll('×', '') ?? '') ?? 1;
  }

  /// Whether [game] was left or played again while one of its animations ran.
  bool _isOver(int game) => !mounted || game != _game;

  /// Brings in the pieces that refilled the tray, one after another (spec
  /// §8, `bandeja.rellenar`); a won game leaves its tray as it is.
  Future<void> _playRefill() async {
    final staying = _staying;
    final view = widget.viewModel.view;
    if (staying == null || view == null || view.phase == PhaseKind.won) {
      return;
    }
    final fresh = [
      for (final piece in view.tray)
        if (!staying.contains(piece.slot)) piece.slot,
    ];
    if (fresh.isNotEmpty) {
      final entry = TrayEntry(
        fresh.length,
        reduced: MediaQuery.disableAnimationsOf(context),
      );
      setState(() {
        _entry = entry;
        _entering = fresh;
      });
      await _playMotion(_entryController, entry.duration, entry.cues);
    }
    if (mounted) {
      setState(() {
        _entry = null;
        _entering = const [];
        _staying = null;
      });
    }
  }

  /// How the piece in [slot] has come into the tray by now.
  EntryLook _entryLookOf(int slot) {
    if (slot == _fadingSlot) {
      return (scale: 1, opacity: _returnController.value);
    }
    final entry = _entry;
    final order = _entering.indexOf(slot);
    if (entry != null && order >= 0) {
      return entry.lookAt(entry.duration * _entryController.value, order);
    }
    final waits = _staying?.contains(slot) == false;
    return (scale: waits ? 0 : 1, opacity: 1);
  }

  /// Drops tray [piece] with its middle on [cell] without a drag (a tap): it
  /// flies from its slot and plays like a drop.
  Future<void> _placeFromTray(PieceView piece, List<int> cell) async {
    final layout = _layout;
    if (layout == null ||
        piece.slot >= layout.slots.length ||
        !widget.viewModel.pieceFitsAt(piece.slot, cell)) {
      await widget.viewModel.apply(PlayerIntent.drop(piece.slot, cell));
      return;
    }
    final from = layout.slots[piece.slot].centre;
    final scale = _trayScale(layout);
    final drag =
        _ActiveDrag(
            piece: piece,
            fromBoard: false,
            origin: from,
            held: from,
            originScale: scale,
          )
          ..snappedTarget = cell
          ..previewCells = dropFootprint(widget.topology, piece.cells, cell)
          ..fits = true;
    await _place(drag, from, scale);
  }

  /// The centre of the held piece, [lift] of the way from its slot to above
  /// the finger.
  static Offset _heldCentre(_ActiveDrag drag, double lift) =>
      Offset.lerp(drag.origin, drag.held, lift)!;

  /// The scale of the held piece, [lift] of the way from its slot's to the
  /// board's.
  double _heldScale(_ActiveDrag drag, double lift) {
    final held = _layout?.board.liftScale ?? 1;
    return drag.originScale + (held - drag.originScale) * lift;
  }

  /// Moves the released piece onto its target at the board's scale before
  /// the move is applied; answers false when the drop was cancelled. Sort
  /// drops in `drop`, Fit snaps in `fSnap`, Lines in 0.73 × `drop` (the
  /// prototype's `place`), all easeOutCubic.
  Future<bool> _settle(_ActiveDrag drag, Offset from, double fromScale) async {
    final view = widget.viewModel.view;
    final renderer = _layout?.board;
    final target = drag.snappedTarget;
    if (view == null || renderer == null || target == null || !mounted) {
      return false;
    }
    final middle = dropMiddleCell(widget.topology, drag.piece.cells);
    setState(() {
      _fadingSlot = null;
      _returning = _ReturningPiece(
        piece: drag.piece,
        from: from,
        to:
            renderer.centreOf(target) -
            renderer.pieceCellOffset(drag.piece, middle),
        hiddenBoardCells: drag.ownBoardCells,
        fromScale: fromScale,
        placing: true,
        squashes: renderer.stacks,
      );
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _returnController.value = 1;
      return true;
    }
    _returnController.duration = renderer.stacks
        ? OnixMotion.drop
        : view.trayUse == TrayUse.pickAndRotate
        ? OnixMotion.fSnap
        : OnixMotion.drop * .73;
    try {
      // The piece stays on its target until the board holds it.
      await _returnController.forward(from: 0).orCancel;
      return mounted;
    } on TickerCanceled {
      return false;
    }
  }

  void _animateReturn({
    required PieceView piece,
    required Offset from,
    required Offset to,
    double fromScale = 1,
    double toScale = 1,
    Set<String> hiddenBoardCells = const {},
    bool toBoard = false,
  }) {
    if (!mounted) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      // It is back at once: in its slot, where it fades in, or on the board.
      setState(() {
        _returning = null;
        _fadingSlot = toBoard ? null : piece.slot;
      });
      _returnController.duration = OnixMotion.reducedBack;
      unawaited(_returnController.forward(from: 0));
      return;
    }
    if ((from - to).distance < 1) {
      setState(() => _returning = null);
      return;
    }
    setState(() {
      _returning = _ReturningPiece(
        piece: piece,
        from: from,
        to: to,
        hiddenBoardCells: hiddenBoardCells,
        fromScale: fromScale,
        toScale: toScale,
      );
    });
    _returnController.duration = OnixMotion.back;
    unawaited(_returnController.forward(from: 0));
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
      _feel(GameMoment.back);
      await widget.viewModel.apply(PlayerIntent.lift(cell));
      return;
    }
    final slot = _pickedSlot(view.tray);
    if (slot != null) {
      await _placeFromTray(view.tray.firstWhere((p) => p.slot == slot), cell);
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
      unawaited(_turnPiece(piece.slot, clockwise: true));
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
    _finishSlide();
    final before = view.board;
    _holdFigures(view);
    _noticeWaits = true;
    final game = _game;
    _kept = before;
    await widget.viewModel.apply(PlayerIntent.swipe(direction));
    if (!mounted || _isOver(game)) {
      return;
    }
    _kept = null;
    _countGained(view);
    final after = widget.viewModel.view?.board;
    final effects = _effectsOfMove;
    final plays = after != null && MergeSlide.plays(effects);
    if (!plays || _gained == 0) {
      setState(() {
        _noticeWaits = false;
        _figures.release(_move);
      });
    }
    if (!plays) {
      if (effects.any((effect) => effect.kind == _refusedKind)) {
        _shakeBoard();
      }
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
    _feel(GameMoment.slide);
    await _playMotion(_mergeController, slide.duration, slide.cues);
    if (!mounted || _mergeSlide != slide) {
      return;
    }
    setState(() => _mergeSlide = null);
    if (widget.viewModel.view?.phase == PhaseKind.lost && !slide.reduced) {
      await _wait(OnixMotion.mLoseWait);
    }
    await _concludeOnceShown();
  }

  /// The effect of a move the rules refuse.
  static const String _refusedKind = 'move-rejected';

  /// Ends the swipe that plays, if any, as if its time had passed: the next
  /// one starts at once and no gesture is lost.
  void _finishSlide() {
    if (_mergeSlide == null) {
      return;
    }
    _mergeController.value = 1;
    _mergeSlide = null;
  }

  /// Answers a swipe that moves nothing; with reduced motion, only the
  /// notice does.
  void _shakeBoard() {
    if (!_effects.reduced) {
      unawaited(_shakeController.forward(from: 0));
    }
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
    if (_resolving || _drag != null) {
      return;
    }
    await widget.viewModel.apply(PlayerIntent.rotate(slot, clockwise ? 1 : -1));
    _feel(GameMoment.turn);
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
    final renderer = _layout?.board;
    if (renderer == null) {
      return;
    }
    final wave = FitWave(
      [
        for (final cell in view.board.cells)
          if (cell.fills.isNotEmpty) cell.position,
      ],
      (cell) => renderer.centreOf(cell).dx,
      reduced: reduced,
    );
    setState(() => _wave = wave);
    _waved = _playMotion(_waveController, wave.duration, wave.cues).then((_) {
      if (mounted) {
        _feel(GameMoment.figureDone);
        setState(() => _wave = null);
      }
    });
  }

  /// Undoes the last move: on a board without a tray (Merge) the board fades
  /// out in 100 ms and back with the state before (spec §7.5); with one, the
  /// pieces that moved fly back to where they were (§7.4).
  Future<void> _undo(SessionView view) async {
    if (_resolving) {
      return;
    }
    _finishSlide();
    if (view.trayUse != TrayUse.none) {
      await _fly(widget.viewModel.undo);
      return;
    }
    _feel(GameMoment.undo);
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.viewModel.undo();
      return;
    }
    final half = OnixMotion.undo * .5;
    await _fadeController
        .animateTo(1, duration: half, curve: OnixMotion.easeInOutCubic)
        .orCancel
        .catchError((_) {});
    if (!mounted) {
      return;
    }
    widget.viewModel.undo();
    await _fadeController
        .animateTo(0, duration: half, curve: OnixMotion.easeInOutCubic)
        .orCancel
        .catchError((_) {});
  }

  /// Runs [change] (an undo or a redo) and moves every piece it relocates in
  /// a straight line to its new place and scale, in 200 ms (spec §7.4).
  Future<void> _fly(VoidCallback change) async {
    if (_resolving) {
      return;
    }
    _returnController.stop();
    _returning = null;
    _fadingSlot = null;
    _feel(GameMoment.undo);
    final before = _placesOf(widget.viewModel.view);
    change();
    final after = _placesOf(widget.viewModel.view);
    if (MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    final moved = {
      for (final MapEntry(key: slot, value: to) in after.entries)
        if (before[slot] case final from? when (from.at - to.at).distance > 1)
          slot: (
            from: from.at,
            to: to.at,
            fromScale: from.scale,
            toScale: to.scale,
          ),
    };
    if (moved.isEmpty) {
      return;
    }
    setState(() => _flying = moved);
    await _flyController.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) {
      setState(() => _flying = const {});
    }
  }

  /// Where each tray piece of [view] is: in its slot, or over the cells it
  /// covers.
  Map<int, ({Offset at, double scale})> _placesOf(SessionView? view) {
    final layout = _layout;
    if (view == null || layout == null) {
      return const {};
    }
    return {
      for (final piece in view.tray)
        if (piece.slot < layout.slots.length)
          piece.slot: piece.isPlaced
              ? (
                  at: layout.board.boundsOf(_cellsOf(piece, view.board)).center,
                  scale: 1,
                )
              : (
                  at: layout.slots[piece.slot].centre,
                  scale: _trayScale(layout),
                ),
    };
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
      onRedo: view.canRedo
          ? () => unawaited(_fly(widget.viewModel.redo))
          : null,
      onPause: playing ? _pause : null,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        bar,
        FiguresRow(
          figures: _figures.over(view.stats),
          rollTime: _rollTime,
          valueKeys: _figureKeys,
          seconds: _clock.seconds,
          best: _best,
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
      _effectsOfMove,
      widget.topology,
      reduced: reduced,
    );
    if (clear.duration > Duration.zero) {
      setState(() => _lineClear = clear);
      await _playMotion(_lineController, clear.duration, clear.cues);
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
    final combo = lines >= 2 || streakText != null;
    if (!combo) {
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
    final effects = _effectsOfMove;
    if (before == null || !mounted || !StackCascade.plays(effects)) {
      return;
    }
    final cascade = StackCascade(
      before,
      effects,
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    setState(() => _cascade = cascade);
    await _playMotion(_cascadeController, cascade.duration, cascade.cues);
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

  /// The tiles a Lines placement draws apart from the board, as a frame of
  /// the stage.
  static StackFrame? _looseFrameOf(LineFrame? line) {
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

  /// [board] without the pieces drawn apart from it, or the board a move
  /// keeps on screen until it starts to play.
  BoardView _boardAtRest(BoardView board) {
    if (_kept case final kept?) {
      return kept;
    }
    final hidden = {
      ...?_drag?.ownBoardCells,
      ...?_returning?.hiddenBoardCells,
      for (final piece in widget.viewModel.view?.tray ?? const <PieceView>[])
        if (piece.isPlaced && _flying.containsKey(piece.slot))
          for (final cell in _cellsOf(piece, board)) _cellKey(cell),
    };
    if (hidden.isEmpty) {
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
    final view = _lastView =
        widget.viewModel.view ?? (_leaving ? _lastView : null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_leaveAndPop());
        }
      },
      child: Listener(
        onPointerDown: (_) => _hint.touched(),
        child: OnixScaffold(
          key: ScreenKeys.game,
          body: view == null
              ? const SizedBox.shrink()
              : IgnorePointer(
                  ignoring: _leaving,
                  child: _body(context, strings, view),
                ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppStrings strings, SessionView view) {
    final noticeKey = widget.viewModel.noticeKey;
    final stage = SafeArea(
      child: Stack(
        children: [
          Column(
            children: [
              _hud(strings, view),
              Expanded(
                child: view.boardHidden
                    ? _hiddenBoard(strings)
                    : FadeTransition(
                        opacity: _stageController,
                        child: LayoutBuilder(
                          builder: (context, constraints) => _stage(
                            context,
                            strings,
                            view,
                            constraints.biggest,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          Positioned.fill(child: EffectsLayer(_effects, key: _layerKey)),
          if (noticeKey.isNotEmpty && !_noticeWaits)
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
    );
    final ending = _ending;
    if (ending == null) {
      return stage;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        stage,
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
              best: _best,
              onStar: (star, {required last}) => _feel(
                last ? GameMoment.lastStar : GameMoment.star,
                step: star,
                note: star,
              ),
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

  /// What shows instead of the board of a timed game while it is paused
  /// (FIT-6).
  Widget _hiddenBoard(AppStrings strings) => Center(
    key: ScreenKeys.boardHidden,
    child: Text(
      strings.text('pauseBoardHidden'),
      style: OnixType.body.copyWith(
        color: DesignColors.of(context).color('text-muted'),
      ),
      textAlign: TextAlign.center,
    ),
  );

  Widget _stage(
    BuildContext context,
    AppStrings strings,
    SessionView view,
    Size size,
  ) {
    final layout = _layout = StageLayout.of(
      widget.renderer,
      view.board,
      view.tray,
      view.traySlots,
      view.trayUse,
      widget.topology,
      size,
    );
    final palette = BoardPalette.of(context);
    final symbols = widget.settings.current.tileSymbols;
    final label = _label;
    return Stack(
      key: _stageKey,
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        GameStage(
          layout: layout,
          board: view.board,
          tray: view.tray,
          use: view.trayUse,
          picked: view.phase == PhaseKind.playing ? _selectedSlot : null,
          hint: view.hintKeys.map(strings.text).join(' · '),
          onBoardDown: _onBoardDown,
          onSlotDown: _onSlotDown,
          onMove: _onPointerMove,
          onUp: _onPointerUp,
          onCancel: _onPointerCancel,
          onPick: (slot) => _onTrayPiece(
            view.tray.firstWhere((piece) => piece.slot == slot),
            view,
          ),
          onTurn: (slot, {required clockwise}) =>
              unawaited(_turnPiece(slot, clockwise: clockwise)),
          motion: _motion,
          palette: palette,
          inSlot: {
            for (final piece in view.tray)
              if (_lookOf(piece, view).drawn) piece.slot,
          },
          painter: () => _movingLayer(layout, view, palette, symbols: symbols),
        ),
        if (_drag != null || _returning != null)
          ListenableBuilder(
            listenable: _motion,
            builder: (context, _) =>
                _floatingPiece(layout, palette, symbols: symbols) ??
                const SizedBox.shrink(),
          ),
        if (label != null) _comboLabel(label, layout),
        HintLayer(
          _hint,
          renderer: layout.board,
          palette: palette,
          symbols: symbols,
        ),
        if (view.phase == PhaseKind.lost)
          if (widget.defeat case final words?)
            DefeatMessage(
              words: words,
              motion: _defeat,
              progress: _defeatController,
              centre: layout.board
                  .boundsOf(view.board.cells.map((c) => c.position))
                  .center,
              plate: layout.board.plateOutline(view.board),
            ),
        if (view.phase == PhaseKind.lost)
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => _skipDefeat(),
            ),
          ),
      ],
    );
  }

  /// The moving layer of the stage at this moment.
  StagePainter _movingLayer(
    StageLayout layout,
    SessionView view,
    Map<String, Color> palette, {
    required bool symbols,
  }) {
    final line = _lineFrame;
    final loose = _cascadeFrame ?? _looseFrameOf(line);
    final merge = _mergeFrame;
    final sheen = _sheen;
    final wave = _wave;
    return StagePainter(
      layout: layout,
      board: loose?.board ?? merge?.board ?? _boardAtRest(view.board),
      palette: palette,
      symbols: symbols,
      tray: [for (final piece in view.tray) _lookOf(piece, view)],
      flights: _flights(view),
      preview: _preview,
      cascade: loose,
      merge: merge,
      sheen: sheen == null
          ? null
          : (
              cells: sheen.cells,
              fill: sheen.fill,
              progress: FitMotion.sheenAt(
                FitMotion.sheenLength * _sheenController.value,
              ),
            ),
      wave: wave,
      waveAt: (wave?.duration ?? Duration.zero) * _waveController.value,
      shake: line?.shake ?? stageShakeAt(_shakeController.value),
      spentAt: view.phase != PhaseKind.lost
          ? null
          : (position) => _defeat.spentAt(
              _defeat.length * _defeatController.value,
              position,
            ),
      traySpent: view.phase != PhaseKind.lost
          ? 0
          : _defeat.trayAt(_defeat.length * _defeatController.value),
      boardOpacity: 1 - _fadeController.value,
    );
  }

  /// How [piece] shows in its slot: a held piece leaves its outline, one on
  /// its way or coming in leaves the slot empty, and a game whose pieces
  /// turn keeps the outline of every piece that is not there (spec §7.1,
  /// §7.4).
  TrayPieceLook _lookOf(PieceView piece, SessionView view) {
    final held = _drag?.piece.slot == piece.slot;
    final moving = _returning?.piece.slot == piece.slot;
    final flying = _flying.containsKey(piece.slot);
    return (
      piece: piece,
      drawn: !piece.isPlaced && !held && !moving && !flying,
      outlined:
          held ||
          (view.trayUse == TrayUse.pickAndRotate &&
              !flying &&
              (piece.isPlaced || moving)),
      entry: _entryLookOf(piece.slot),
      turn: _turnOf(piece.slot),
    );
  }

  List<PieceFlight> _flights(SessionView view) {
    final e = OnixMotion.easeInOutCubic.transform(_flyController.value);
    return [
      for (final piece in view.tray)
        if (_flying[piece.slot] case final flight?)
          (
            piece: piece,
            at: Offset.lerp(flight.from, flight.to, e)!,
            scale: flight.fromScale + (flight.toScale - flight.fromScale) * e,
          ),
    ];
  }

  DropPreview? get _preview {
    final drag = _drag;
    return drag == null
        ? null
        : (
            cells: drag.previewCells,
            fits: drag.fits,
            fill: drag.piece.fill,
            blocked: drag.blockedCells,
            rows: drag.filledRows,
            opacity: _hoverController.value,
          );
  }

  /// The piece off the board and the tray: held, settling or going back.
  Widget? _floatingPiece(
    StageLayout layout,
    Map<String, Color> palette, {
    required bool symbols,
  }) {
    final drag = _drag;
    if (drag != null) {
      final lift = _lift;
      return DraggedPiece(
        piece: drag.piece,
        center: _heldCentre(drag, lift),
        renderer: layout.board,
        palette: palette,
        symbols: symbols,
        scale: _heldScale(drag, lift),
        lift: lift,
      );
    }
    final returning = _returning;
    if (returning == null) {
      return null;
    }
    final e = OnixMotion.easeOutCubic.transform(_returnController.value);
    return DraggedPiece(
      piece: returning.piece,
      center: returning.centreAt(e),
      renderer: layout.board,
      palette: palette,
      symbols: symbols,
      scale: returning.scaleAt(e),
      lift: 0,
      shadow: false,
    );
  }

  /// The combo label with its first line on the label height of the stage
  /// (spec §7.3, the prototype's `label`).
  Widget _comboLabel(({String text, String? sub}) label, StageLayout layout) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _labelController,
      builder: (context, text) {
        final frame = LineClear.labelAt(
          LineClear.labelLength * _labelController.value,
          reduced: reduced,
        );
        return Positioned(
          left: 0,
          right: 0,
          top: layout.labelY - _labelRoom - frame.rise,
          child: RepaintBoundary(
            child: Opacity(
              opacity: frame.opacity.clamp(0, 1),
              child: Transform.scale(scale: frame.scale, child: text),
            ),
          ),
        );
      },
      child: IgnorePointer(
        child: Baseline(
          baseline: _labelRoom,
          baselineType: TextBaseline.alphabetic,
          child: SizedBox(
            width: double.infinity,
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
                    letterSpacing: 0,
                    color: OnixColors.ivory,
                    shadows: [
                      Shadow(color: Color(0x80000000), offset: Offset(0, 2)),
                    ],
                  ),
                ),
                if (label.sub != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label.sub!,
                      style: const TextStyle(
                        fontFamily: OnixType.family,
                        fontSize: 16,
                        height: 1,
                        letterSpacing: 0,
                        color: OnixColors.gold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The room over the first line of the combo label.
  static const double _labelRoom = 40;

  /// Where the notice goes: 124 under the safe area (spec §2.4).
  static const double _noticeTop = 124;
}
