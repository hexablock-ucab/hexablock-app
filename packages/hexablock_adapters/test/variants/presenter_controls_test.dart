import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';
import '../support/random_mother.dart';

class _StillClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 8);
}

HexaMergeEngine _mergeGame({int target = 2048}) => const GameAssembler()
    .newGame(
      HexaMergeFactory(
        7,
        RandomMother.seeded(),
        HexTopology(),
        2,
        const MergeScoringPolicy(),
        SlideMergeRule<NumberTile>(),
        target: NumberTile(target),
      ),
    )
    .engine;

HexaFitEngine _fitGame() {
  final document = LevelFileMother.bundled('hexa-fit')['hexa-fit-001.json']!;
  final level = LevelFileMother.fitMapper().toLevel(document);
  return const GameAssembler()
      .newGame(HexaFitFactory(level, _StillClock()))
      .engine;
}

HexaSortEngine _sortGame() {
  final document = LevelFileMother.bundled('hexa-sort')['hexa-sort-001.json']!;
  final level = LevelFileMother.sortMapper().toLevel(document);
  return const GameAssembler()
      .newGame(
        HexaSortFactory(
          level,
          RandomMother.seeded(),
          const SortScoringPolicy(),
          const CascadeTransferRule(),
        ),
      )
      .engine;
}

HexaLinesEngine _linesGame() {
  final topology = HexTopology();
  final catalog = [
    LinesPiece(
      Shape({
        Coordinate(const [0, 0]),
      }, topology),
      TileColor.red,
    ),
  ];
  return const GameAssembler()
      .newGame(
        HexaLinesFactory(
          catalog,
          7,
          RandomMother.seeded(),
          topology,
          4,
          const LinesScoringPolicy(),
          LineClearRule<TileColor>(),
        ),
      )
      .engine;
}

void main() {
  test(
    'should_announce_the_configured_target_when_the_target_tile_is_formed',
    () {
      final game = _mergeGame(target: 64);
      final events = [
        TargetReached([
          Coordinate(const [0, 0]),
        ]),
      ];

      final notice = const MergePresenter().noticeOf(events, game.state);

      expect(notice.key, 'mergeReachedTitle');
      expect(notice.args, {'target': 64});
    },
  );

  test('should_announce_nothing_when_tiles_only_merge', () {
    final game = _mergeGame();
    final events = [
      TilesMerged([
        Coordinate(const [0, 0]),
      ]),
    ];

    final notice = const MergePresenter().noticeOf(events, game.state);

    expect(notice.key, isEmpty);
  });

  test('should_offer_no_tray_and_the_swipe_hint_when_merge_is_presented', () {
    final game = _mergeGame();

    final view = const MergePresenter().present(game.state, game.phase);

    expect(view.trayUse, TrayUse.none);
    expect(view.hintKeys, ['mergeSwipe', 'mergeRule']);
  });

  test('should_let_the_player_pick_or_drag_a_stack_when_sort_is_presented', () {
    final game = _sortGame();

    final view = const SortPresenter().present(game.state, game.phase);

    expect(view.trayUse, TrayUse.pick);
    expect(view.hintKeys, ['sortDragStack']);
  });

  test(
    'should_let_the_player_pick_and_rotate_pieces_when_fit_is_presented',
    () {
      final game = _fitGame();

      final view = FitPresenter(HexTopology()).present(game.state, game.phase);

      expect(view.trayUse, TrayUse.pickAndRotate);
      expect(view.hintKeys, isEmpty);
    },
  );

  test('should_let_the_player_pick_pieces_when_lines_is_presented', () {
    final game = _linesGame();

    final view = LinesPresenter(
      HexTopology(),
      LineClearRule<TileColor>(),
    ).present(game.state, game.phase);

    expect(view.trayUse, TrayUse.pick);
    expect(view.hintKeys, isEmpty);
  });

  test('should_announce_nothing_when_a_variant_without_notices_moves', () {
    final game = _fitGame();

    final notice = FitPresenter(HexTopology()).noticeOf(const [], game.state);

    expect(notice.key, isEmpty);
  });
}
