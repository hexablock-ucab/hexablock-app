import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_mother.dart';
import 'fake_clock.dart';
import 'level_mother.dart';

/// Object Mother of Hexa Fit (AGENTS.md §5).
///
/// Static factories with optional parameters build valid Fit levels, pieces,
/// states, outcomes and results with the domain's builders (ADR-0006). Every
/// default is valid: the level is the figure (0,0) (1,0) (2,0) (0,1) with two
/// horizontal dominoes, which piece 0 at (1,0) and piece 1 turned one step
/// at (0,0) cover. When a constructor changes, only this file changes.
abstract final class FitMother {
  /// The cell `[q, r]` of the hexagonal topology.
  static Coordinate at(int q, int r) => LevelMother.at(q, r);

  /// Coordinates from `[q, r]` pairs.
  static List<Coordinate> cells(List<List<int>> pairs) =>
      LevelMother.cells(pairs);

  /// The default figure: four cells.
  static const List<List<int>> figure = LevelMother.fitFigure;

  /// The six cells around (0,0) as `[q, r]` pairs: a figure with a hole.
  static List<List<int>> ringAroundOrigin() => [
    for (final c in LevelMother.hex().neighborsOf(at(0, 0)))
      [c.component(0), c.component(1)],
  ];

  /// A Hexa Fit level; every default is valid.
  static FitLevel level({
    List<List<int>> figure = LevelMother.fitFigure,
    List<List<List<int>>> pieces = LevelMother.fitPieces,
    int parMoves = 3,
    int parSeconds = 30,
    String topology = 'hex',
    int number = 1,
  }) => LevelMother.fitLevel(
    figure: figure,
    pieces: pieces,
    parMoves: parMoves,
    parSeconds: parSeconds,
    topology: topology,
    number: number,
  );

  /// A level builder with the registered topologies and nothing else.
  static FitLevelBuilder emptyBuilder() =>
      FitLevelBuilder(LevelMother.topologies());

  /// The factory of [level] (the default level) on [clock].
  static HexaFitFactory factory({FitLevel? level, IClock? clock}) =>
      HexaFitFactory(level ?? FitMother.level(), clock ?? FakeClock());

  /// The progress model of [level] (the default level).
  static IProgressModel progress({FitLevel? level}) =>
      factory(level: level).createProgressModel();

  /// The piece [id] with the outline [cells]; by default a domino.
  static FitPiece piece({
    int id = 0,
    List<List<int>> cells = const [
      [0, 0],
      [1, 0],
    ],
  }) => FitPiece(id, BoardMother.shape(cells));

  /// The first piece the default level hands out.
  static FitPiece firstPiece() => level().pieceSource().next().piece;

  /// A state of the default level after turning each piece of [turned] by
  /// its steps and then placing each piece of [placed] with its origin at
  /// `(q, r)`, through the state's own transitions.
  static FitState state({
    Map<int, int> turned = const {},
    Map<int, (int, int)> placed = const {},
  }) {
    final fit = level();
    var state = FitState.start(fit.emptyBoard(), fit.pieceSource());
    turned.forEach((piece, steps) => state = state.withRotated(piece, steps));
    placed.forEach(
      (piece, at) =>
          state = state.withPlaced(piece, FitMother.at(at.$1, at.$2)),
    );
    return state;
  }

  /// An outcome that ends as [end] after [moves] and, when given, [seconds].
  static GameOutcome outcome({
    GameEnd end = GameEnd.won,
    int moves = 3,
    int? seconds,
  }) {
    final outcome = GameOutcome(end, {'moves': moves});
    return seconds == null ? outcome : outcome.withSeconds(seconds);
  }

  /// A Fit result with [stars], [moves] and [seconds], achieved on [day] of
  /// December 2026 (UTC).
  static GameResult result({
    int stars = 3,
    int moves = 3,
    int seconds = 30,
    int day = 1,
  }) => (
    stats: {'stars': stars, 'moves': moves, 'seconds': seconds},
    achievedAt: DateTime.utc(2026, 12, day),
  );
}
