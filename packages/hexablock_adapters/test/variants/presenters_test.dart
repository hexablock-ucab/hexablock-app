import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';
import '../support/random_mother.dart';
import '../support/square_topology.dart';

class _StillClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 3);
}

/// The first bundled Hexa Sort level: goal 1, thresholds 16 and 11.
SortLevel _sortLevel() => LevelFileMother.sortMapper().toLevel(
  LevelFileMother.bundled('hexa-sort')['hexa-sort-001.json']!,
);

/// The first bundled Hexa Fit level: par of 5 moves and 30 seconds.
FitLevel _fitLevel() => LevelFileMother.fitMapper().toLevel(
  LevelFileMother.bundled('hexa-fit')['hexa-fit-001.json']!,
);

HexaSortEngine _sortGame() => const GameAssembler()
    .newGame(
      HexaSortFactory(
        _sortLevel(),
        RandomMother.seeded(),
        const SortScoringPolicy(),
        const CascadeTransferRule(),
      ),
    )
    .engine;

HexaFitEngine _fitGame() => const GameAssembler()
    .newGame(HexaFitFactory(_fitLevel(), _StillClock()))
    .engine;

/// What the HUD reads of each figure: label, shape, value, total, note.
List<Object> _figures(SessionView view) => [
  for (final stat in view.stats)
    [
      stat.labelKey,
      stat.shape,
      stat.value,
      stat.total,
      stat.clockLimit,
      stat.noteKey,
      stat.noteArgs,
    ],
];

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

HexaMergeEngine _mergeGame() => const GameAssembler()
    .newGame(
      HexaMergeFactory(
        7,
        RandomMother.seeded(),
        HexTopology(),
        2,
        const MergeScoringPolicy(),
        SlideMergeRule<NumberTile>(),
      ),
    )
    .engine;

/// The cell [at] as the screen names it.
List<int> _cell(Coordinate at) => [at.component(0), at.component(1)];

/// The first Hexa Fit level after its first tray piece was turned once;
/// returns the slot of that piece.
int _rotateFirstFitPiece(HexaFitEngine game) {
  final presenter = FitPresenter(HexTopology());
  final slot = presenter.present(game.state, game.phase).tray.first.slot;
  game.submit(presenter.toMove(PlayerIntent.rotate(slot), game.state));
  return slot;
}

/// The first cell a player can tap to drop the piece in [slot]: the drop
/// lands the middle of the piece on the tapped cell (dropAnchor).
Coordinate _firstFitFor(HexaFitEngine game, int slot) {
  final presenter = FitPresenter(HexTopology());
  return [
    for (final position in game.state.board.coordinates)
      if (presenter
          .toMove(PlayerIntent.drop(slot, _cell(position)), game.state)
          .validate(game.state)
          .accepted)
        position,
  ].first;
}

void main() {
  group('LinesPresenter', () {
    final presenter = LinesPresenter(HexTopology(), LineClearRule<TileColor>());

    test('should_understand_the_drop_when_the_player_plays_lines', () {
      final intent = PlayerIntent.drop(0, [0, 0]);

      final understood = presenter.understands(intent);

      expect(understood, isTrue);
    });

    test('should_ignore_a_tap_when_the_player_plays_lines', () {
      final intent = PlayerIntent.tap([0, 0]);

      final understood = presenter.understands(intent);

      expect(understood, isFalse);
    });

    test('should_still_offer_three_slots_when_a_piece_left_the_tray', () {
      final game = _linesGame();
      final slot = presenter.present(game.state, game.phase).tray.first.slot;

      game.submit(
        presenter.toMove(PlayerIntent.drop(slot, [0, 0]), game.state),
      );

      final view = presenter.present(game.state, game.phase);
      expect(view.tray, hasLength(2));
      expect(view.traySlots, 3);
    });

    test(
      'should_place_the_tray_piece_when_the_player_drops_it_on_the_board',
      () {
        final game = _linesGame();
        final before = presenter.present(game.state, game.phase);
        final piece = before.tray.first;
        final intent = PlayerIntent.drop(piece.slot, [0, 0]);

        final accepted = game.submit(presenter.toMove(intent, game.state));

        final view = presenter.present(game.state, game.phase);
        expect(accepted, isTrue);
        expect(before.tray, hasLength(3));
        expect(view.board.cells, hasLength(61));
        expect(
          view.board.cells.where((c) => c.fills.contains(piece.fill)),
          hasLength(piece.cells.length),
        );
        expect(view.tray.map((p) => p.slot), isNot(contains(piece.slot)));
        expect(view.stats.map((s) => s.labelKey), [
          'hudScore',
          'hudBest',
          'hudStreak',
        ]);
        expect(view.stats.first.value, '${piece.cells.length}');
        expect(view.stats[1].shape, FigureShape.best);
        expect(view.stats[1].value, '${piece.cells.length}');
        expect(view.stats.last.value, '—');
        expect(view.streak, 0);
        expect(view.levelNumber, 0);
      },
    );
  });

  group('The end of an endless game', () {
    test('should_tell_the_best_score_when_no_lines_piece_fits', () {
      final game = _linesGame();
      final presenter = LinesPresenter(
        HexTopology(),
        LineClearRule<TileColor>(),
      );

      final summary = presenter.present(game.state, PhaseKind.lost).summary!;

      expect(summary.leadKey, 'linesOverLead');
      expect(summary.retryKey, 'overNewGame');
      expect(summary.lines.single.shape, FigureShape.best);
    });

    test(
      'should_tell_the_highest_tile_when_no_merge_swipe_changes_the_board',
      () {
        final game = _mergeGame();
        const presenter = MergePresenter();

        final summary = presenter.present(game.state, PhaseKind.lost).summary!;

        expect(summary.leadKey, 'mergeOverLead');
        expect(summary.lines.map((line) => line.labelKey), [
          'resultHighest',
          'resultBest',
        ]);
      },
    );
  });

  group('SortPresenter', () {
    const presenter = SortPresenter();

    List<String> namesOf(ColorStack stack) => [
      for (final color in stack.tiles) color.name,
    ];

    test(
      'should_understand_only_a_dropped_stack_when_the_player_plays_sort',
      () {
        final intents = [
          PlayerIntent.drop(1, const [0, 0]),
          PlayerIntent.tap(const [0, 0]),
          PlayerIntent.lift(const [0, 0]),
          PlayerIntent.swipe(0),
        ];

        final understood = intents.map(presenter.understands).toList();

        expect(understood, [isTrue, isFalse, isFalse, isFalse]);
      },
    );

    test('should_place_the_chosen_stack_when_the_screen_drops_its_slot_on_an_empty_cell', () {
      final game = _sortGame();
      final chosen = game.state.offered[2]!;
      final intent = PlayerIntent.drop(2, const [0, 0]);

      game.submit(presenter.toMove(intent, game.state));

      final view = presenter.present(game.state, game.phase);
      final center = view.board.cells.firstWhere(
        (c) => c.position[0] == 0 && c.position[1] == 0,
      );
      expect(center.fills, namesOf(chosen));
      expect(center.label, '${chosen.topBlock.size}');
      expect(view.board.cells, hasLength(19));
      expect(view.tray.map((p) => p.slot), [0, 1]);
      expect(view.stats.map((s) => s.labelKey), [
        'hudBlocks',
        'hudScore',
        'hudMoves',
      ]);
      expect(view.stats.last.value, '1');
    });

    test('should_show_each_offered_stack_with_all_its_tiles_when_sort_is_presented', () {
      final game = _sortGame();

      final view = presenter.present(game.state, game.phase);

      expect(view.tray, hasLength(3));
      for (final piece in view.tray) {
        final stack = game.state.offered[piece.slot]!;
        expect(piece.cells, [
          [0, 0],
        ]);
        expect(piece.fills, namesOf(stack));
        expect(piece.fill, stack.topBlock.color.name);
      }
    });

    test('should_sum_the_level_up_when_the_goal_is_met', () {
      final game = _sortGame();
      final leveled = presenter.forLevel(_sortLevel());

      final summary = leveled.present(game.state, PhaseKind.won).summary!;

      expect(summary.titleKey, 'winTitle');
      expect(summary.leadKey, 'winSortLeadOne');
      expect(summary.score, 0);
      expect(summary.lines.map((line) => line.labelKey), [
        'resultMoves',
        'resultBlocks',
        'winThreeStarsWith',
      ]);
      expect(summary.lines.last.noteArgs, {'n': 10});
    });

    test('should_tell_the_missing_block_when_the_board_fills_up', () {
      final game = _sortGame();
      final leveled = presenter.forLevel(_sortLevel());

      final summary = leveled.present(game.state, PhaseKind.lost).summary!;

      expect(summary.titleKey, 'sortLoseTitle');
      expect(summary.leadKey, 'sortLoseLeadOne');
      expect(summary.retryKey, 'overRetry');
    });

    test('should_have_no_summary_when_the_game_still_plays', () {
      final game = _sortGame();
      final leveled = presenter.forLevel(_sortLevel());

      final view = leveled.present(game.state, PhaseKind.playing);

      expect(view.summary, isNull);
    });

    test('should_show_the_blocks_goal_the_next_star_and_the_stars_in_play_when_the_level_is_known', () {
      final game = _sortGame();
      final leveled = presenter.forLevel(_sortLevel());

      final view = leveled.present(game.state, game.phase);

      expect(_figures(view), [
        ['hudBlocks', FigureShape.goal, '0', 1, 0, '', <String, Object>{}],
        ['hudScore', FigureShape.score, '0', 0, 0, '', <String, Object>{}],
        [
          'hudMoves',
          FigureShape.plain,
          '0',
          0,
          0,
          'hudNextStar',
          {'k': 3, 'n': 10},
        ],
        ['hudStars', FigureShape.stars, '3', 0, 0, '', <String, Object>{}],
      ]);
    });
  });

  group('FitPresenter', () {
    final presenter = FitPresenter(HexTopology());

    test('should_count_a_move_when_the_player_rotates_a_piece', () {
      final game = _fitGame();
      final slot = presenter.present(game.state, game.phase).tray.first.slot;

      game.submit(presenter.toMove(PlayerIntent.rotate(slot), game.state));

      final turned = presenter.present(game.state, game.phase);
      expect(turned.stats.first.value, '1');
    });

    test('should_show_the_moves_and_time_with_their_pars_and_the_stars_in_play_when_the_level_is_known', () {
      final game = _fitGame();
      final leveled = presenter.forLevel(_fitLevel());

      final view = leveled.present(game.state, game.phase);

      expect(_figures(view), [
        [
          'hudMoves',
          FigureShape.plain,
          '0',
          0,
          0,
          'hudPar',
          {'n': '5'},
        ],
        [
          'hudTime',
          FigureShape.clock,
          '',
          0,
          0,
          'hudPar',
          {'n': '0:30'},
        ],
        ['hudStars', FigureShape.stars, '3', 0, 30, '', <String, Object>{}],
      ]);
    });

    test('should_turn_counter_clockwise_in_one_move_when_rotation_steps_are_negative', () {
      final game = _fitGame();
      final slot = presenter.present(game.state, game.phase).tray.first.slot;

      final accepted = game.submit(
        presenter.toMove(PlayerIntent.rotate(slot, -1), game.state),
      );

      final turned = presenter.present(game.state, game.phase);
      expect(accepted, isTrue);
      expect(turned.stats.first.value, '1');
    });

    test('should_cover_the_cells_of_the_piece_when_the_player_drops_it', () {
      final game = _fitGame();
      final slot = _rotateFirstFitPiece(game);
      final free = game.state.freePieces.first;
      final placed = _firstFitFor(game, slot);

      game.submit(
        presenter.toMove(PlayerIntent.drop(slot, _cell(placed)), game.state),
      );

      final afterDrop = presenter.present(game.state, game.phase);
      final pieceView = afterDrop.tray.firstWhere((p) => p.slot == slot);
      expect(
        afterDrop.board.cells.where((c) => c.fills.isNotEmpty),
        hasLength(free.size),
      );
      expect(afterDrop.tray, hasLength(game.state.pieces.length));
      expect([pieceView.isPlaced, pieceView.canRotate], [isTrue, isFalse]);
    });

    test(
      'should_relocate_a_placed_piece_when_dropped_onto_another_free_spot',
      () {
        final game = _fitGame();
        final slot = presenter.present(game.state, game.phase).tray.first.slot;
        final firstSpot = _firstFitFor(game, slot);
        game.submit(
          presenter.toMove(
            PlayerIntent.drop(slot, _cell(firstSpot)),
            game.state,
          ),
        );
        final secondSpot = [
          for (final at in game.state.board.coordinates)
            if (presenter
                .toMove(PlayerIntent.drop(slot, _cell(at)), game.state)
                .validate(game.state)
                .accepted)
              at,
        ].first;

        final accepted = game.submit(
          presenter.toMove(
            PlayerIntent.drop(slot, _cell(secondSpot)),
            game.state,
          ),
        );

        expect(accepted, isTrue);
        expect(game.state.moves, 2);
      },
    );

    test('should_return_the_piece_to_the_tray_when_the_player_lifts_it', () {
      final game = _fitGame();
      final slot = _rotateFirstFitPiece(game);
      final placed = _firstFitFor(game, slot);
      game.submit(
        presenter.toMove(PlayerIntent.drop(slot, _cell(placed)), game.state),
      );

      game.submit(
        presenter.toMove(PlayerIntent.lift(_cell(placed)), game.state),
      );

      final afterLift = presenter.present(game.state, game.phase);
      final pieceView = afterLift.tray.firstWhere((p) => p.slot == slot);
      expect([pieceView.isPlaced, pieceView.canRotate], [isFalse, isTrue]);
      expect(afterLift.stats.first.value, '3');
    });

    test('should_refuse_to_lift_when_the_cell_holds_no_piece', () {
      final game = _fitGame();
      final empty = game.state.board.emptyCoordinates.first;

      final accepted = game.submit(
        presenter.toMove(PlayerIntent.lift(_cell(empty)), game.state),
      );

      expect(accepted, isFalse);
    });

    test('should_ignore_a_tap_when_the_player_plays_fit', () {
      final intent = PlayerIntent.tap([0, 0]);

      final understood = presenter.understands(intent);

      expect(understood, isFalse);
    });
  });

  group('MergePresenter', () {
    const presenter = MergePresenter();

    test('should_understand_the_swipe_when_the_player_plays_merge', () {
      final intent = PlayerIntent.swipe(0);

      final understood = presenter.understands(intent);

      expect(understood, isTrue);
    });

    test('should_ignore_a_tap_when_the_player_plays_merge', () {
      final intent = PlayerIntent.tap([0, 0]);

      final understood = presenter.understands(intent);

      expect(understood, isFalse);
    });

    test(
      'should_swipe_tiles_and_present_board_and_score_when_the_player_swipes',
      () {
        final game = _mergeGame();
        final intent = PlayerIntent.swipe(0);

        final accepted = game.submit(presenter.toMove(intent, game.state));

        final view = presenter.present(game.state, game.phase);
        expect(accepted, isTrue);
        expect(view.board.cells, hasLength(19));
        final occupied = view.board.cells.where((c) => c.fills.isNotEmpty);
        expect(occupied, isNotEmpty);
        for (final cell in occupied) {
          expect(cell.label, isNotEmpty);
          expect(cell.fills, ['merge-${cell.label}']);
        }
        expect(view.tray, isEmpty);
        expect(view.stats.map((s) => s.labelKey), [
          'hudScore',
          'hudBest',
          'hudHighest',
        ]);
        expect(view.stats.first.value, '${game.state.score}');
        final highest = occupied
            .map((c) => int.parse(c.label))
            .reduce((a, b) => a > b ? a : b);
        expect(view.stats.last.value, '$highest');
      },
    );

    test('should_present_target_notice_when_target_tile_is_reached', () {
      final game = _mergeGame();
      final reached = game.state.withTargetReached();

      final view = presenter.present(reached, game.phase);

      expect(
        [view.stats.last.labelKey, view.stats.last.noteKey],
        ['hudHighest', 'hudTarget'],
      );
      expect(view.stats.last.noteArgs, {'n': 2048});
    });
  });

  group('dropAnchor', () {
    test('should_put_the_middle_cell_on_the_tapped_cell_when_a_line_of_three_is_dropped', () {
      final line = [
        Coordinate(const [0, 0]),
        Coordinate(const [1, 0]),
        Coordinate(const [2, 0]),
      ];

      final anchor = dropAnchor(HexTopology(), line, const [3, -1]);

      expect(anchor, Coordinate(const [2, -1]));
    });

    test('should_keep_the_tapped_cell_when_the_piece_has_one_cell', () {
      final dot = [
        Coordinate(const [0, 0]),
      ];

      final anchor = dropAnchor(HexTopology(), dot, const [1, 2]);

      expect(anchor, Coordinate(const [1, 2]));
    });

    test('should_put_the_cell_nearest_the_others_on_the_tapped_cell_when_a_bent_piece_is_dropped', () {
      final arc = [
        Coordinate(const [1, 0]),
        Coordinate(const [1, -1]),
        Coordinate(const [0, -1]),
        Coordinate(const [-1, 0]),
      ];

      final anchor = dropAnchor(HexTopology(), arc, const [0, 0]);

      expect(anchor, Coordinate(const [0, 1]));
    });

    test('should_put_the_centre_cell_on_the_tapped_cell_when_a_bar_of_three_square_cells_is_dropped', () {
      final bar = [
        Coordinate(const [0, 0]),
        Coordinate(const [0, 1]),
        Coordinate(const [0, 2]),
      ];

      final anchor = dropAnchor(SquareTopology(), bar, const [5, 5]);

      expect(anchor, Coordinate(const [5, 4]));
    });

    test('should_put_the_corner_on_the_tapped_cell_when_an_l_of_three_square_cells_is_dropped', () {
      final corner = [
        Coordinate(const [0, 0]),
        Coordinate(const [1, 0]),
        Coordinate(const [1, -1]),
      ];

      final anchor = dropAnchor(SquareTopology(), corner, const [0, 0]);

      expect(anchor, Coordinate(const [-1, 0]));
    });

    test('should_compute_middle_cell_and_footprint_around_target_when_piece_is_dropped', () {
      const bar = [
        [0, 0],
        [1, 0],
        [2, 0],
      ];

      final footprint = dropFootprint(HexTopology(), bar, const [0, 0]);

      expect(dropMiddleCell(HexTopology(), bar), const [1, 0]);
      expect(footprint, const [
        [-1, 0],
        [0, 0],
        [1, 0],
      ]);
    });
  });
}
