import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_mother.dart';
import 'lines_mother.dart';
import 'recording_listener.dart';

/// Testing API for Hexa Lines (AGENTS.md §5).
///
/// Wraps the assembled [HexaLinesEngine], its capabilities, its progress
/// model and a state listener behind `given...`, `when...` and `then...`
/// operations so each test tells one game story with a single Act.
class LinesTestApi {
  LinesTestApi._(this._factory, this._assembled) {
    _assembled.engine.addListener(_listener);
  }

  /// Starts a new game through [GameAssembler.newGame] and [HexaLinesFactory].
  factory LinesTestApi.newGame({
    List<LinesPiece>? catalog,
    int seed = 7,
    int radius = 4,
  }) {
    final factory = LinesMother.factory(
      entries: catalog,
      seed: seed,
      radius: radius,
    );
    return LinesTestApi._(factory, const GameAssembler().newGame(factory));
  }

  /// Starts a game from a custom [board] and [pieces] sequence via
  /// [GameAssembler.resumeGame] so rule tests set exact board arrangements.
  /// The game draws from [catalog], by default the [pieces] themselves.
  factory LinesTestApi.onBoard({
    int radius = 4,
    Map<(int, int), TileColor> occupied = const {},
    List<LinesPiece>? pieces,
    List<LinesPiece>? catalog,
    int seed = 7,
  }) {
    final entries = catalog ?? pieces;
    final factory = LinesMother.factory(
      entries: entries,
      seed: seed,
      radius: radius,
    );
    final source = pieces != null
        ? LinesMother.fixedSource(pieces)
        : LinesMother.seededSource(seed: seed, entries: entries);
    final initial = LinesState.start(
      LinesMother.board(radius: radius, occupied: occupied),
      source,
      entries ?? LinesMother.catalog(),
    );
    return LinesTestApi._(
      factory,
      const GameAssembler().resumeGame(factory, initial),
    );
  }

  final HexaLinesFactory _factory;
  final AssembledGame<TileColor, LinesMove, LinesState> _assembled;
  final RecordingListener<LinesState> _listener = RecordingListener();

  HexaLinesEngine get _engine => _assembled.engine;

  /// Starts on a board of seven cells where only the middle one is empty.
  factory LinesTestApi.withOneEmptyCell({
    List<LinesPiece>? pieces,
    List<LinesPiece>? catalog,
    int seed = 7,
  }) => LinesTestApi.onBoard(
    radius: 1,
    occupied: {
      for (final cell in const [
        (1, 0),
        (0, 1),
        (-1, 1),
        (-1, 0),
        (0, -1),
        (1, -1),
      ])
        cell: TileColor.red,
    },
    pieces: pieces,
    catalog: catalog,
    seed: seed,
  );

  /// A crowded board whose empty cells never touch each other, with three
  /// single pieces on the tray; the next trays come from [catalog].
  factory LinesTestApi.withOnlySingleCellsFree({
    required List<LinesPiece> catalog,
    int seed = 7,
  }) {
    final factory = LinesMother.factory(entries: catalog, seed: seed);
    final single = LinesMother.monomino();
    return LinesTestApi._(
      factory,
      const GameAssembler().resumeGame(
        factory,
        LinesMother.rawState(
          onBoard: LinesMother.crowdedBoard(),
          withTray: LinesMother.tray([single, single, single]),
          source: LinesMother.seededSource(seed: seed, entries: catalog),
        ),
      ),
    );
  }

  // Given.

  /// Plays `(slot, q, r)` moves in Arrange.
  LinesTestApi givenMovesPlayed(List<(int, int, int)> moves) {
    for (final (slot, q, r) in moves) {
      _engine.submit((slot: slot, at: BoardMother.at(q, r)));
    }
    return this;
  }

  /// Rebuilds the game in a new session from the current state and saved
  /// `sourceCursor` (FR-16).
  LinesTestApi givenResumedFromCursor({List<LinesPiece>? catalog}) {
    final current = _engine.state;
    final traySlots = <LinesPiece?>[
      for (var slot = 0; slot < 3; slot++) current.offered[slot],
    ];
    final restoredSource = LinesMother.seededSource(entries: catalog)
        .restoredAt(current.sourceCursor);
    final state = LinesMother.rawState(
      onBoard: current.board,
      withTray: LinesMother.tray(traySlots),
      score: current.score,
      streak: current.streak,
      source: restoredSource,
      cellsPlacedLastMove: current.cellsPlacedLastMove,
      linesClearedLastMove: current.linesClearedLastMove,
    );
    return LinesTestApi._(
      _factory,
      const GameAssembler().resumeGame(_factory, state),
    );
  }

  // When.

  /// Places the piece of [slot] at `[q, r]`; answers whether accepted.
  bool whenPlacing(int slot, int q, int r) =>
      _engine.submit((slot: slot, at: BoardMother.at(q, r)));

  /// Plays a sequence of `(slot, q, r)` moves as one story Act.
  void whenPlayingSequence(List<(int, int, int)> moves) =>
      givenMovesPlayed(moves);

  /// Asks the game's capabilities to undo.
  bool whenUndoing() => _assembled.capabilities.undo();

  // Then.

  /// The current phase.
  PhaseKind get thenPhase => _engine.phase;

  /// Total cell count of the board.
  int get thenBoardSize => _engine.board.coordinates.length;

  /// Occupied cells mapped to their color.
  Map<Coordinate, TileColor> get thenOccupied => _engine.board.occupied;

  /// Color at `[q, r]`, or null when empty.
  TileColor? thenColorAt(int q, int r) =>
      _engine.board.occupied[BoardMother.at(q, r)];

  /// Where the source of the next trays stands (FR-16).
  int get thenCursor => _engine.state.sourceCursor;

  /// The sizes of the offered pieces, by slot.
  List<int> get thenOfferedSizes => [
    for (final piece in _engine.state.offered.values) piece.size,
  ];

  /// Offered tray pieces keyed by slot.
  Map<int, LinesPiece> get thenOffered => _engine.state.offered;

  /// Current score.
  int get thenScore => _engine.state.score;

  /// Current streak.
  int get thenStreak => _engine.state.streak;

  /// Last state change notified by the engine.
  StateChange<LinesState> get thenLastChange => _listener.changes.last;

  /// Events emitted on the last change.
  List<GameEvent> get thenLastEvents => _listener.changes.last.events;

  /// Rejection key of the last change.
  String get thenRejection => _listener.changes.last.rejection;

  /// Current outcome reported by the engine.
  GameOutcome get thenOutcome => _engine.outcome;

  /// Capabilities of the assembled game.
  CapabilitySet get thenCapabilities => _assembled.capabilities;

  /// Progress model of the assembled game.
  IProgressModel get thenProgressModel => _assembled.progressModel;
}
