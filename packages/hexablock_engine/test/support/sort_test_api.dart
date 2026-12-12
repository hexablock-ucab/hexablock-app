import 'package:hexablock_engine/hexablock_engine.dart';

import 'recording_listener.dart';
import 'sort_mother.dart';

/// Testing API of Hexa Sort (AGENTS.md §5).
///
/// It holds the assembled [HexaSortEngine] with its real rules, cascade,
/// scoring and progress model, and a listener of its changes, behind
/// `given...`, `when...` and `then...` operations, so each test tells one
/// game story with a single act. Stacks are letters, bottom first, as in
/// [SortMother]. The tests never see a constructor; when one changes, only
/// this file and the Object Mother change.
class SortTestApi {
  SortTestApi._(this._assembled) {
    _assembled.engine.addListener(_listener);
  }

  /// A new game of a level of [radius] and [goal] with the level's own tray,
  /// through [GameAssembler.newGame]. [firstThreshold] and [secondThreshold]
  /// are the moves of the level's stars.
  factory SortTestApi.newGame({
    int radius = 2,
    int goal = 1,
    int firstThreshold = 16,
    int secondThreshold = 11,
  }) => SortTestApi._(
    const GameAssembler().newGame(
      SortMother.factory(
        SortMother.level(
          radius: radius,
          goal: goal,
          firstThreshold: firstThreshold,
          secondThreshold: secondThreshold,
        ),
      ),
    ),
  );

  /// A game of a level of [radius] and [goal] resumed on a board that holds
  /// [stacks] (keyed by `(q, r)`), through [GameAssembler.resumeGame]. The
  /// tray offers [offered] in slot 0 and [alsoOffered] in slots 1 and 2, and
  /// then the stacks of [next], so a rule test controls every stack.
  factory SortTestApi.onBoard(
    Map<(int, int), String> stacks, {
    String offered = 'v',
    List<String> alsoOffered = const ['v', 'v'],
    List<String> next = const ['v', 'v', 'v'],
    int radius = 2,
    int goal = 1,
  }) => SortTestApi._(
    const GameAssembler().resumeGame(
      SortMother.factory(SortMother.level(radius: radius, goal: goal)),
      SortMother.state(
        stacks,
        offered: offered,
        alsoOffered: alsoOffered,
        next: next,
        radius: radius,
      ),
    ),
  );

  final AssembledGame<ColorStack, SortMove, SortState> _assembled;
  final RecordingListener<SortState> _listener = RecordingListener();

  HexaSortEngine get _engine => _assembled.engine;

  SortState get _state => _engine.state;

  IProgressModel get _progress => _assembled.progressModel;

  // Given.

  /// The stack of the first slot that holds one placed on each cell of
  /// [cells] (`(q, r)`), in order.
  SortTestApi givenStacksPlaced(List<(int, int)> cells) {
    for (final (q, r) in cells) {
      final slot = _state.offered.keys.first;
      _engine.submit((slot: slot, at: SortMother.at(q, r)));
    }
    return this;
  }

  // When.

  /// Places the stack of [slot] on `(q, r)`; answers whether it was
  /// accepted.
  bool whenPlacing(int q, int r, {int slot = 0}) =>
      _engine.submit((slot: slot, at: SortMother.at(q, r)));

  /// Places the stack of the first slot that holds one on each cell of
  /// [cells] (`(q, r)`), in order.
  void whenPlayingSequence(List<(int, int)> cells) => givenStacksPlaced(cells);

  /// Asks the game's progress model whether [outcome] earns a result.
  bool whenAskingWhetherItEarnsAResult(GameOutcome outcome) =>
      _progress.earnsResult(outcome);

  /// Asks the game's progress model for the result of [outcome] reached
  /// [at].
  GameResult whenBuildingTheResult(GameOutcome outcome, DateTime at) =>
      _progress.resultOf(outcome, at);

  /// Asks the game's progress model whether [candidate] beats [best].
  bool whenComparing(GameResult candidate, GameResult best) =>
      _progress.isBetter(candidate, best);

  // Then.

  /// What the board holds, as letters keyed by `(q, r)`.
  Map<(int, int), String> get thenBoard => SortMother.contents(_state.board);

  /// The stack on `(q, r)` as letters, or null when the cell is empty.
  String? thenStackAt(int q, int r) => thenBoard[(q, r)];

  /// The stacks the tray offers, as letters keyed by slot.
  Map<int, String> get thenTray => SortMother.offeredIn(_state.offered);

  /// Whether the board has an empty cell left.
  bool get thenHasEmptyCell => _state.hasEmptyCell;

  /// The stacks placed so far.
  int get thenMoves => _state.moves;

  /// The points so far.
  int get thenScore => _state.score;

  /// The blocks removed so far.
  int get thenGoals => _state.goals;

  /// The tiles the last cascade removed.
  int get thenTilesRemovedLastMove => _state.tilesRemovedLastMove;

  /// The phase of the game.
  PhaseKind get thenPhase => _engine.phase;

  /// What the game measured.
  GameOutcome get thenOutcome => _engine.outcome;

  /// The kinds of the events of the last change, in order.
  List<String> get thenLastEventKinds => [
    for (final event in _listener.changes.last.events) event.kind,
  ];

  /// The cells of each event of the last change, as `(q, r)`, in order.
  List<List<(int, int)>> get thenLastEventCells => [
    for (final event in _listener.changes.last.events)
      [for (final at in event.cells) (at.component(0), at.component(1))],
  ];

  /// How many tiles each event of the last change moved or removed, in order.
  List<int> get thenLastEventAmounts => [
    for (final event in _listener.changes.last.events) event.amount,
  ];

  /// The rejection key of the last change; empty when it was applied.
  String get thenRejection => _listener.changes.last.rejection;
}
