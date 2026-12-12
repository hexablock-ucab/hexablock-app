import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_mother.dart';
import 'fake_clock.dart';
import 'game_mother.dart';
import 'recording_listener.dart';
import 'test_game.dart';
import 'test_tile.dart';

/// Testing API of the generic engine (AGENTS.md §5).
///
/// It holds the engine under test, instantiated with a test cell type that
/// belongs to no variant, so the tests show that the engine depends on no
/// concrete variant (assignment §3.6, C-23c). It exposes `given...` methods
/// that return `this`, one `when...` method per player action and `then...`
/// queries of the resulting game. The tests never see a constructor; when
/// one changes, only this file and the Object Mother change.
class GameEngineTestApi {
  GameEngineTestApi._(this._factory, this._game, this._clock) {
    _game.engine.addListener(_listener);
  }

  /// A new game of the test variant on a regular board of [radius], won at
  /// [target] points. Pieces come from a fake source seeded with [seed], or
  /// are exactly [pieces]. [undo], [undoLimit], [redo] and [timed] choose
  /// the capabilities; a timed game reads a fake clock.
  factory GameEngineTestApi.newGame({
    int radius = 1,
    int seed = 7,
    int target = 1000,
    List<int>? pieces,
    bool undo = false,
    int? undoLimit,
    bool redo = false,
    bool timed = false,
    bool hidesBoardWhilePaused = false,
  }) {
    final clock = FakeClock();
    final factory = GameMother.factory(
      radius: radius,
      seed: seed,
      target: target,
      pieces: pieces,
      undo: undo,
      undoLimit: undoLimit,
      redo: redo,
      clock: timed ? clock : null,
      hidesBoardWhilePaused: hidesBoardWhilePaused,
    );
    return GameEngineTestApi._(factory, GameMother.newGame(factory), clock);
  }

  final TestFactory _factory;
  final AssembledGame<TestTile, TestMove, TestState> _game;
  final FakeClock _clock;
  final RecordingListener<TestState> _listener = RecordingListener();

  GameEngine<TestTile, TestMove, TestState> get _engine => _game.engine;

  // Given.

  /// Pieces placed on the cells of [pairs] (`[q, r]`), in order.
  GameEngineTestApi givenPlacedAt(List<List<int>> pairs) {
    for (final pair in pairs) {
      _engine.submit((at: BoardMother.at(pair[0], pair[1])));
    }
    return this;
  }

  /// The game paused.
  GameEngineTestApi givenPaused() {
    _engine.pause();
    return this;
  }

  /// The game resumed.
  GameEngineTestApi givenResumed() {
    _engine.resume();
    return this;
  }

  /// The last move undone.
  GameEngineTestApi givenUndone() {
    _game.capabilities.undo();
    return this;
  }

  /// The clock advanced by [by].
  GameEngineTestApi givenClockAdvanced(Duration by) {
    _clock.advance(by);
    return this;
  }

  /// The listener of the test no longer registered.
  GameEngineTestApi givenListenerRemoved() {
    _engine.removeListener(_listener);
    return this;
  }

  /// The game saved now and resumed in a new session from the same factory.
  GameEngineTestApi givenResumedInANewSession() => whenResumedInANewSession();

  // When.

  /// Places the next piece on `[q, r]`; answers whether it was accepted.
  bool whenPlacing(int q, int r) => _engine.submit((at: BoardMother.at(q, r)));

  /// Queries whether placing on `[q, r]` would be accepted without applying it.
  bool whenCheckingPlacement(int q, int r) =>
      _engine.accepts((at: BoardMother.at(q, r)));

  /// Places one piece on each cell of [pairs] (`[q, r]`), in order.
  void whenPlayingMoves(List<List<int>> pairs) => givenPlacedAt(pairs);

  /// Pauses the game.
  void whenPausing() => _engine.pause();

  /// Resumes the game.
  void whenResuming() => _engine.resume();

  /// Undoes the last move; answers what the capabilities answered.
  bool whenUndoing() => _game.capabilities.undo();

  /// Redoes the last undone move; answers what the capabilities answered.
  bool whenRedoing() => _game.capabilities.redo();

  /// Advances the clock by [by].
  void whenClockAdvances(Duration by) => _clock.advance(by);

  /// The game saved now and resumed in a new session from the same factory.
  GameEngineTestApi whenResumedInANewSession() => GameEngineTestApi._(
    _factory,
    const GameAssembler().resumeGame(_factory, _engine.state),
    _clock,
  );

  // Then.

  /// The phase of the game.
  PhaseKind get thenPhase => _engine.phase;

  /// The contents of the board.
  Map<Coordinate, TestTile> get thenBoard => _engine.board.occupied;

  /// The content of `[q, r]`, or null when the cell is empty.
  TestTile? thenTileAt(int q, int r) =>
      _engine.board.occupied[BoardMother.at(q, r)];

  /// The score of the game.
  int get thenScore => _engine.state.score;

  /// The moves of the game.
  int get thenMoves => _engine.state.moves;

  /// The changes the engine notified to the test's listener.
  List<StateChange<TestState>> get thenChanges => _listener.changes;

  /// The last change the engine notified.
  StateChange<TestState> get thenLastChange => _listener.changes.last;

  /// What the game measured.
  GameOutcome get thenOutcome => _engine.outcome;

  /// The capabilities of the game.
  CapabilitySet get thenCapabilities => _game.capabilities;

  /// The progress model of the game.
  IProgressModel get thenProgressModel => _game.progressModel;

  /// The time of the game's clock.
  DateTime get thenNow => _clock.now;
}
