import 'package:hexablock_engine/hexablock_engine.dart';

import 'fake_clock.dart';
import 'fake_random_source.dart';
import 'test_game.dart';
import 'test_tile.dart';

/// Object Mother of the generic engine's objects (AGENTS.md §5).
///
/// Static factories with optional parameters build factories of the test
/// variant, outcomes, changes, capability sets, histories, piece sources,
/// phases and progress models. Every default is valid, so a test changes
/// only the part it is about. When a constructor changes, only this file
/// (or the Testing API) changes.
abstract final class GameMother {
  /// A factory of the test variant: a regular board of [radius], pieces from
  /// a seeded fake source (or exactly [pieces], by value), won at [target].
  static TestFactory factory({
    int radius = 1,
    int seed = 7,
    int target = 1000,
    List<int>? pieces,
    bool undo = false,
    int? undoLimit,
    bool redo = false,
    IClock? clock,
    bool hidesBoardWhilePaused = false,
  }) => TestFactory(
    radius: radius,
    seed: seed,
    random: FakeRandomSource(),
    target: target,
    pieces: pieces == null ? null : [for (final v in pieces) TestTile(v)],
    undo: undo,
    undoLimit: undoLimit,
    redo: redo,
    clock: clock,
    hidesBoardWhilePaused: hidesBoardWhilePaused,
  );

  /// A game of the test variant, assembled from [factory].
  static AssembledGame<TestTile, TestMove, TestState> newGame([
    TestFactory? factory,
  ]) => const GameAssembler().newGame(factory ?? GameMother.factory());

  /// The outcome of a finished game.
  static GameOutcome outcome({
    GameEnd end = GameEnd.lost,
    Map<String, int> stats = const {'score': 10},
  }) => GameOutcome(end, stats);

  /// A change of a game whose state is a plain number.
  static StateChange<int> stateChange({
    ChangeCause cause = ChangeCause.moveApplied,
    String rejection = '',
  }) => StateChange(
    before: 0,
    after: 1,
    cause: cause,
    events: const [],
    phase: PhaseKind.playing,
    rejection: rejection,
  );

  /// A capability set over a new game: an undo history when [undo], a
  /// redoable one when [redo], a stopwatch when [timer].
  static CapabilitySet capabilities({
    bool undo = false,
    bool redo = false,
    bool timer = false,
    bool hidesBoardWhilePaused = false,
  }) => CapabilitySet(
    undoable: undo ? history() : null,
    redoable: redo ? redoableHistory() : null,
    timer: timer ? GameStopwatch<TestState>(FakeClock()) : null,
    hidesBoardWhilePaused: hidesBoardWhilePaused,
  );

  /// A game without optional capabilities.
  static CapabilitySet noCapabilities() => CapabilitySet.none();

  /// An undo history of a new game that keeps [limit] snapshots.
  static SnapshotHistory<TestState, TestSnapshot> history({int? limit}) {
    final engine = newGame().engine;
    return SnapshotHistory(engine, engine.state, limit);
  }

  /// A redoable history of a new game.
  static RedoableSnapshotHistory<TestState, TestSnapshot> redoableHistory() {
    final engine = newGame().engine;
    return RedoableSnapshotHistory(engine, engine.state);
  }

  /// A seeded piece source of test tiles, at [seed].
  static IPieceSource<TestTile> seededSource(int seed) =>
      SeededPieceSource(FakeRandomSource().seeded(seed), TestRecipe());

  /// A fixed piece source over tiles of [values].
  static IPieceSource<TestTile> fixedSource(List<int> values) =>
      FixedPieceSource([for (final v in values) TestTile(v)]);

  /// A tray of [capacity] slots with no piece yet.
  static Tray<TestTile> emptyTray(int capacity) => Tray.empty(capacity);

  /// A tray whose slots hold tiles of [values]; null is an empty slot.
  static Tray<TestTile> tray(List<int?> values) =>
      Tray([for (final v in values) v == null ? null : TestTile(v)]);

  /// The phase a game starts in.
  static GamePhase playing() => const PlayingPhase();

  /// The progress model of the endless games.
  static IProgressModel highScore() => const HighScoreProgress();

  /// A result with [score] reached [at] (UTC by default).
  static GameResult result(int score, {DateTime? at}) =>
      (stats: {'score': score}, achievedAt: at ?? DateTime.utc(2026, 12, 2));
}
