import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';
import '../support/random_mother.dart';

class _StillClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 3);
}

HexaSortEngine _sortGame() {
  final document = LevelFileMother.bundled('hexa-sort')['hexa-sort-001.json']!;
  final level = LevelFileMother.sortMapper().toLevel(document);
  return const GameAssembler()
      .newGame(HexaSortFactory(level, RandomMother.seeded()))
      .engine;
}

HexaFitEngine _fitGame() {
  final document = LevelFileMother.bundled('hexa-fit')['hexa-fit-001.json']!;
  final level = LevelFileMother.fitMapper().toLevel(document);
  return const GameAssembler()
      .newGame(HexaFitFactory(level, _StillClock()))
      .engine;
}

HexaLinesEngine _linesGame() {
  final topology = HexTopology();
  LinesPiece piece(List<List<int>> pairs, TileColor color) => LinesPiece(
    Shape({for (final pair in pairs) Coordinate(pair)}, topology),
    color,
  );
  final catalog = [
    piece(const [
      [0, 0],
    ], TileColor.red),
    piece(const [
      [0, 0],
      [1, 0],
    ], TileColor.cyan),
  ];
  return const GameAssembler()
      .newGame(HexaLinesFactory(catalog, 7, RandomMother.seeded(), topology, 4))
      .engine;
}

HexaMergeEngine _mergeGame() => const GameAssembler()
    .newGame(HexaMergeFactory(7, RandomMother.seeded(), HexTopology(), 2))
    .engine;

void main() {
  group('LinesPresenter', () {
    const presenter = LinesPresenter();

    test(
      'should_place_the_tray_piece_when_the_player_drops_it_on_the_board',
      () {
        final game = _linesGame();
        final before = presenter.present(game.state, game.phase);
        final piece = before.tray.first;
        final intent = PlayerIntent.drop(piece.slot, [0, 0]);

        final understood = presenter.understands(intent);
        final accepted = game.submit(presenter.toMove(intent, game.state));
        final view = presenter.present(game.state, game.phase);

        expect(understood, isTrue);
        expect(presenter.understands(PlayerIntent.tap([0, 0])), isFalse);
        expect(accepted, isTrue);
        expect(before.tray, hasLength(3));
        expect(view.board.cells, hasLength(61));
        expect(
          view.board.cells.where((c) => c.fills.contains(piece.fill)),
          hasLength(piece.cells.length),
        );
        expect(view.tray.map((p) => p.slot), isNot(contains(piece.slot)));
        expect(view.stats.map((s) => s.labelKey), ['statScore', 'statStreak']);
        expect(view.stats.first.value, '${piece.cells.length}');
        expect(view.stats.last.value, '0');
      },
    );
  });

  group('SortPresenter', () {
    const presenter = SortPresenter();

    test(
      'should_place_the_offered_stack_when_the_player_taps_an_empty_cell',
      () {
        final game = _sortGame();
        final intent = PlayerIntent.tap([0, 0]);

        final understood = presenter.understands(intent);
        game.submit(presenter.toMove(intent, game.state));
        final view = presenter.present(game.state, game.phase);

        expect(understood, isTrue);
        expect(presenter.understands(PlayerIntent.swipe(0)), isFalse);
        final center = view.board.cells.firstWhere(
          (c) => c.position[0] == 0 && c.position[1] == 0,
        );
        expect(center.fills, ['red']);
        expect(center.label, '1');
        expect(view.board.cells, hasLength(19));
        expect(view.tray.single.fill, 'red');
        expect(view.stats.map((s) => s.labelKey), [
          'statGoals',
          'statScore',
          'statMovesShort',
        ]);
        expect(view.stats.last.value, '1');
      },
    );
  });

  group('FitPresenter', () {
    const presenter = FitPresenter();

    test('should_place_turn_and_lift_pieces_when_the_player_drops_rotates_and_lifts', () {
      final game = _fitGame();
      final slot = presenter.present(game.state, game.phase).tray.first.slot;
      final free = game.state.freePieces.first;

      game.submit(presenter.toMove(PlayerIntent.rotate(slot), game.state));
      final turned = presenter.present(game.state, game.phase);
      final placed = [
        for (final position in game.state.board.coordinates)
          if (presenter
              .toMove(
                PlayerIntent.drop(slot, [
                  position.component(0),
                  position.component(1),
                ]),
                game.state,
              )
              .validate(game.state)
              .accepted)
            position,
      ].first;
      game.submit(
        presenter.toMove(
          PlayerIntent.drop(slot, [placed.component(0), placed.component(1)]),
          game.state,
        ),
      );
      final afterDrop = presenter.present(game.state, game.phase);
      game.submit(
        presenter.toMove(
          PlayerIntent.lift([placed.component(0), placed.component(1)]),
          game.state,
        ),
      );
      final afterLift = presenter.present(game.state, game.phase);

      expect(turned.stats.single.value, '1');
      expect(
        afterDrop.board.cells.where((c) => c.fills.isNotEmpty),
        hasLength(free.size),
      );
      expect(afterDrop.tray, hasLength(game.state.pieces.length));
      final placedSlot = afterDrop.tray.firstWhere((p) => p.slot == slot);
      expect([placedSlot.isPlaced, placedSlot.canRotate], [isTrue, isFalse]);
      final liftedSlot = afterLift.tray.firstWhere((p) => p.slot == slot);
      expect([liftedSlot.isPlaced, liftedSlot.canRotate], [isFalse, isTrue]);
      expect(afterLift.stats.single.value, '3');
    });

    test(
      'should_turn_left_and_relocate_a_placed_piece_in_one_move_when_requested',
      () {
        final game = _fitGame();
        final slot = presenter.present(game.state, game.phase).tray.first.slot;

        final turnedLeft = game.submit(
          presenter.toMove(PlayerIntent.rotate(slot, -1), game.state),
        );
        final validCells = [
          for (final position in game.state.board.coordinates)
            if (presenter
                .toMove(
                  PlayerIntent.drop(slot, [
                    position.component(0),
                    position.component(1),
                  ]),
                  game.state,
                )
                .validate(game.state)
                .accepted)
              [position.component(0), position.component(1)],
        ];
        final firstSpot = validCells.first;
        game.submit(
          presenter.toMove(PlayerIntent.drop(slot, firstSpot), game.state),
        );
        final secondSpot = [
          for (final position in game.state.board.coordinates)
            if (presenter
                .toMove(
                  PlayerIntent.drop(slot, [
                    position.component(0),
                    position.component(1),
                  ]),
                  game.state,
                )
                .validate(game.state)
                .accepted)
              [position.component(0), position.component(1)],
        ].first;
        final relocated = game.submit(
          presenter.toMove(PlayerIntent.drop(slot, secondSpot), game.state),
        );

        expect(turnedLeft, isTrue);
        expect(relocated, isTrue);
        expect(game.state.moves, 3);
      },
    );

    test('should_refuse_to_lift_when_the_cell_holds_no_piece', () {
      final game = _fitGame();
      final empty = game.state.board.emptyCoordinates.first;

      final accepted = game.submit(
        presenter.toMove(
          PlayerIntent.lift([empty.component(0), empty.component(1)]),
          game.state,
        ),
      );

      expect(accepted, isFalse);
      expect(presenter.understands(PlayerIntent.tap([0, 0])), isFalse);
    });
  });

  group('MergePresenter', () {
    const presenter = MergePresenter();

    test(
      'should_swipe_tiles_and_present_board_and_score_when_the_player_swipes',
      () {
        final game = _mergeGame();
        final intent = PlayerIntent.swipe(0);

        final understood = presenter.understands(intent);
        final accepted = game.submit(presenter.toMove(intent, game.state));
        final view = presenter.present(game.state, game.phase);

        expect(understood, isTrue);
        expect(presenter.understands(PlayerIntent.tap([0, 0])), isFalse);
        expect(accepted, isTrue);
        expect(view.board.cells, hasLength(19));
        final occupied = view.board.cells.where((c) => c.fills.isNotEmpty);
        expect(occupied, isNotEmpty);
        for (final cell in occupied) {
          expect(cell.label, isNotEmpty);
          expect(cell.fills, ['merge-${cell.label}']);
        }
        expect(view.tray, isEmpty);
        expect(view.stats.map((s) => s.labelKey), ['statScore']);
        expect(view.stats.single.value, '${game.state.score}');
      },
    );

    test('should_present_target_notice_when_target_tile_is_reached', () {
      final game = _mergeGame();
      final reached = game.state.withTargetReached();

      final view = presenter.present(reached, game.phase);

      expect(view.stats.map((s) => s.labelKey), ['statScore', 'mergeTarget']);
      expect(view.stats.last.value, '2048');
    });
  });

  group('dropAnchor', () {
    test('should_put_the_middle_cell_on_the_tapped_cell_when_a_line_of_three_is_dropped', () {
      final line = [
        Coordinate(const [0, 0]),
        Coordinate(const [1, 0]),
        Coordinate(const [2, 0]),
      ];

      final anchor = dropAnchor(line, const [3, -1]);

      expect(anchor, Coordinate(const [2, -1]));
    });

    test('should_keep_the_tapped_cell_when_the_piece_has_one_cell', () {
      final dot = [
        Coordinate(const [0, 0]),
      ];

      final anchor = dropAnchor(dot, const [1, 2]);

      expect(anchor, Coordinate(const [1, 2]));
    });

    test('should_cover_the_same_cells_in_drop_footprint_as_the_anchored_piece_when_dropped', () {
      const shape = [
        [0, 0],
        [1, 0],
        [2, 0],
      ];

      final middle = dropMiddleCell(shape);
      final footprint = dropFootprint(shape, const [3, -1]);

      expect(middle, const [1, 0]);
      expect(footprint, const [
        [2, -1],
        [3, -1],
        [4, -1],
      ]);
    });
  });

  group('SortPresenter gestures', () {
    test(
      'should_place_the_offered_stack_when_the_screen_drops_or_lifts_it',
      () {
        const presenter = SortPresenter();

        final understood = [
          presenter.understands(PlayerIntent.drop(0, const [0, 0])),
          presenter.understands(PlayerIntent.lift(const [0, 0])),
        ];

        expect(understood, [isTrue, isTrue]);
      },
    );
  });
}
