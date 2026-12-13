import 'package:hexablock_engine/hexablock_engine.dart';

import 'board_mother.dart';
import 'fake_random_source.dart';

/// Object Mother of Hexa Lines domain objects (AGENTS.md §5).
///
/// Builds valid pieces, catalogs, trays, boards, states, rules and factories
/// with optional parameters so tests speak only in the language of the game.
abstract final class LinesMother {
  /// A poly-hex piece from `[q, r]` pairs and [color].
  static LinesPiece piece(
    List<List<int>> pairs, {
    TileColor color = TileColor.cyan,
  }) => LinesPiece(BoardMother.shape(pairs), color);

  /// A 1-cell monomino at `[0, 0]`.
  static LinesPiece monomino({TileColor color = TileColor.red}) => piece(const [
    [0, 0],
  ], color: color);

  /// A 2-cell horizontal domino `[(0, 0), (1, 0)]`.
  static LinesPiece domino({TileColor color = TileColor.cyan}) => piece(const [
    [0, 0],
    [1, 0],
  ], color: color);

  /// A 3-cell horizontal bar `[(0, 0), (1, 0), (2, 0)]`.
  static LinesPiece bar3({TileColor color = TileColor.green}) => piece(const [
    [0, 0],
    [1, 0],
    [2, 0],
  ], color: color);

  /// A 4-cell cluster `[(0, 0), (1, 0), (0, 1), (1, -1)]`.
  static LinesPiece cluster4({TileColor color = TileColor.yellow}) =>
      piece(const [
        [0, 0],
        [1, 0],
        [0, 1],
        [1, -1],
      ], color: color);

  /// A 5-cell bar `[(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)]`.
  static LinesPiece bar5({TileColor color = TileColor.violet}) => piece(const [
    [0, 0],
    [1, 0],
    [2, 0],
    [3, 0],
    [4, 0],
  ], color: color);

  /// Default catalog of varied 1..5 cell pieces across colors.
  static List<LinesPiece> catalog() => [
    monomino(),
    domino(),
    bar3(),
    cluster4(),
    bar5(),
  ];

  /// A [CatalogRecipe] over [entries] (or the default catalog).
  static CatalogRecipe recipe([List<LinesPiece>? entries]) =>
      CatalogRecipe(entries ?? catalog());

  /// A [Tray] with [slots].
  static Tray<LinesPiece> tray(List<LinesPiece?> slots) => Tray(slots);

  /// A seeded piece source from [seed] over [entries].
  static IPieceSource<LinesPiece> seededSource({
    int seed = 7,
    List<LinesPiece>? entries,
  }) => SeededPieceSource(FakeRandomSource(seed), recipe(entries));

  /// A fixed piece source delivering [pieces] in order.
  static IPieceSource<LinesPiece> fixedSource(List<LinesPiece> pieces) =>
      FixedPieceSource(pieces);

  /// A regular hexagonal board of [radius] with [occupied] cells colored.
  static Board<TileColor> board({
    int radius = 4,
    Map<(int, int), TileColor> occupied = const {},
  }) {
    final builder = BoardBuilder<TileColor>(BoardMother.hex()).regular(radius);
    occupied.forEach(
      (pos, color) => builder.withCell(BoardMother.at(pos.$1, pos.$2), color),
    );
    return builder.build();
  }

  /// A board of radius 4 with every third cell empty, so no two empty cells
  /// touch and only a piece of one cell fits.
  static Board<TileColor> crowdedBoard() => board(
    occupied: {
      for (final cell in board().coordinates)
        if ((cell.component(0) - cell.component(1)) % 3 != 0)
          (cell.component(0), cell.component(1)): TileColor.red,
    },
  );

  /// A [LinesState] built directly with its constructor for invariant tests
  /// and saved-game restoration.
  static LinesState rawState({
    Board<TileColor>? onBoard,
    Tray<LinesPiece>? withTray,
    int score = 0,
    int streak = 0,
    IPieceSource<LinesPiece>? source,
    int cellsPlacedLastMove = 0,
    int linesClearedLastMove = 0,
  }) => LinesState(
    onBoard ?? board(),
    withTray ?? tray([monomino(), domino(), bar3()]),
    score,
    streak,
    source ?? seededSource(),
    cellsPlacedLastMove,
    linesClearedLastMove,
  );

  /// Standard [LinesScoringPolicy].
  static LinesScoringPolicy scoring() => const LinesScoringPolicy();

  /// Standard [HexaLinesRules].
  static HexaLinesRules rules({IScoringPolicy<LinesState>? scoringPolicy}) =>
      HexaLinesRules(
        scoringPolicy ?? scoring(),
        LineClearRule<TileColor>(),
        catalog(),
      );

  /// A [HexaLinesFactory] configured with optional overrides.
  static HexaLinesFactory factory({
    List<LinesPiece>? entries,
    int seed = 7,
    int radius = 4,
  }) => HexaLinesFactory(
    entries ?? catalog(),
    seed,
    FakeRandomSource(),
    BoardMother.hex(),
    radius,
    scoring(),
    LineClearRule<TileColor>(),
  );
}
