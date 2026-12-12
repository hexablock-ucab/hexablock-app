import 'package:hexablock_engine/hexablock_engine.dart';

import 'fake_clock.dart';
import 'fit_mother.dart';
import 'recording_listener.dart';

/// Testing API for Hexa Fit (AGENTS.md §5).
///
/// Wraps the assembled [HexaFitEngine], its capabilities, its progress model,
/// a fake clock and a state listener behind `given...`, `when...` and
/// `then...` operations so each test tells one game story with a single Act.
/// The default level is the one of [FitMother]: piece 0 at (1,0) and piece 1
/// turned one step at (0,0) cover the figure.
class FitTestApi {
  FitTestApi._(this._clock, this._assembled) {
    _assembled.engine.addListener(_listener);
  }

  /// Starts a new game of the default level through [GameAssembler.newGame]
  /// and [HexaFitFactory].
  factory FitTestApi.newGame({int parMoves = 3, int parSeconds = 30}) =>
      FitTestApi._start(
        FitMother.level(parMoves: parMoves, parSeconds: parSeconds),
      );

  /// A new game on a line of six cells with three dominoes, which has room to
  /// relocate a piece onto another one.
  factory FitTestApi.onALine() => FitTestApi._start(
    FitMother.level(
      figure: const [
        [0, 0],
        [1, 0],
        [2, 0],
        [3, 0],
        [4, 0],
        [5, 0],
      ],
      pieces: const [
        [
          [0, 0],
          [1, 0],
        ],
        [
          [0, 0],
          [1, 0],
        ],
        [
          [0, 0],
          [1, 0],
        ],
      ],
    ),
  );

  factory FitTestApi._start(FitLevel level) {
    final clock = FakeClock();
    final factory = FitMother.factory(level: level, clock: clock);
    return FitTestApi._(clock, const GameAssembler().newGame(factory));
  }

  final FakeClock _clock;
  final AssembledGame<int, FitMove, FitState> _assembled;
  final RecordingListener<FitState> _listener = RecordingListener();

  HexaFitEngine get _engine => _assembled.engine;

  // Given.

  /// Places [piece] with its origin at `[q, r]` in Arrange.
  FitTestApi givenPlaced(int piece, int q, int r) =>
      _given(whenPlacing(piece, q, r), 'place piece $piece at ($q, $r)');

  /// Relocates [piece] to `[q, r]` in Arrange (FIT-8).
  FitTestApi givenRelocated(int piece, int q, int r) =>
      _given(whenRelocating(piece, q, r), 'relocate piece $piece to ($q, $r)');

  /// Turns [piece] by [steps] in Arrange.
  FitTestApi givenRotated(int piece, int steps) =>
      _given(whenRotating(piece, steps), 'rotate piece $piece');

  /// Covers the figure in three moves: place 0, rotate 1, place 1.
  FitTestApi givenSolved() =>
      givenPlaced(0, 1, 0).givenRotated(1, 1).givenPlaced(1, 0, 0);

  /// Undoes the last move in Arrange.
  FitTestApi givenUndone() => _given(whenUndoing(), 'undo');

  /// Redoes the last undone move in Arrange.
  FitTestApi givenRedone() => _given(whenRedoing(), 'redo');

  /// Lets [time] pass on the clock in Arrange.
  FitTestApi givenTimePassed(Duration time) {
    whenTimePasses(time);
    return this;
  }

  /// Pauses the game in Arrange.
  FitTestApi givenPaused() {
    _engine.pause();
    return this;
  }

  /// Resumes the game in Arrange.
  FitTestApi givenResumed() {
    _engine.resume();
    return this;
  }

  // An Arrange step that the game refuses is a broken test, not a result.
  FitTestApi _given(bool accepted, String step) {
    if (!accepted) {
      throw StateError('the game refused the Arrange step "$step"');
    }
    return this;
  }

  // When.

  /// Places [piece] with its origin at `[q, r]`; answers whether accepted.
  bool whenPlacing(int piece, int q, int r) =>
      _engine.submit(PlaceFitPiece(piece, FitMother.at(q, r)));

  /// Moves placed [piece] to `[q, r]` (FIT-8); answers whether accepted.
  bool whenRelocating(int piece, int q, int r) =>
      _engine.submit(RelocateFitPiece(piece, FitMother.at(q, r)));

  /// Takes [piece] off the board; answers whether accepted.
  bool whenRemoving(int piece) => _engine.submit(RemoveFitPiece(piece));

  /// Turns [piece] by [steps]; answers whether accepted.
  bool whenRotating(int piece, int steps) =>
      _engine.submit(RotateFitPiece(piece, steps));

  /// Covers the figure in three moves as one story Act.
  void whenSolving() => givenSolved();

  /// Asks the game's capabilities to undo; answers whether it tried.
  bool whenUndoing() => _assembled.capabilities.undo();

  /// Asks the game's capabilities to redo; answers whether it tried.
  bool whenRedoing() => _assembled.capabilities.redo();

  /// Lets [time] pass on the clock.
  void whenTimePasses(Duration time) => _clock.advance(time);

  // Then.

  /// The current state.
  FitState get thenState => _engine.state;

  /// The current phase.
  PhaseKind get thenPhase => _engine.phase;

  /// The current outcome reported by the engine.
  GameOutcome get thenOutcome => _engine.outcome;

  /// The rejection key of the last change the engine notified.
  String get thenRejection => _listener.changes.last.rejection;

  /// The capabilities of the assembled game.
  CapabilitySet get thenCapabilities => _assembled.capabilities;
}
