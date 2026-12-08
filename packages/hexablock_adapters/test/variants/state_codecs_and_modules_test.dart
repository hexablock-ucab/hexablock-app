import 'dart:io';

import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/disk_asset_reader.dart';

void main() {
  final hexTopology = HexTopology();
  final topologies = TopologyRegistry()..register(hexTopology);
  const levelMapper = LevelMapper();
  late List<LinesPiece> linesCatalog;

  setUpAll(() async {
    linesCatalog = await AssetLinesCatalog(
      const DiskAssetReader(),
      hexTopology,
    ).load();
  });

  String readBundledLevel(String gameId, int number) => File(
    '../../app/assets/levels/$gameId/$gameId-${number.toString().padLeft(3, '0')}.json',
  ).readAsStringSync();

  group('IStateCodec round-trip for all 4 variants', () {
    test(
      'should_round_trip_lines_state_including_cursor_when_encoded_and_decoded',
      () {
        final random = Mulberry32(77);
        final factory = HexaLinesFactory(
          linesCatalog,
          77,
          random,
          hexTopology,
          4,
        );
        final assembled = const GameAssembler().newGame(factory);
        final initial = assembled.engine.state;
        final slot = initial.offered.keys.first;
        final anchor = initial.board.coordinates.firstWhere(
          (at) => initial.canPlace(slot, at),
        );
        assembled.engine.submit((slot: slot, at: anchor));
        final before = assembled.engine.state;

        final codec = LinesStateMapper(hexTopology, random, linesCatalog);
        final restored = codec.decode(codec.encode(before));

        expect(restored.score, before.score);
        expect(restored.streak, before.streak);
        expect(restored.sourceCursor, before.sourceCursor);
        expect(restored.board.occupied, before.board.occupied);
        expect(restored.offered.keys, before.offered.keys);
        expect(restored.cellsPlacedLastMove, before.cellsPlacedLastMove);
        expect(restored.linesClearedLastMove, before.linesClearedLastMove);
      },
    );

    test(
      'should_round_trip_merge_state_including_cursor_when_encoded_and_decoded',
      () {
        final random = Mulberry32(42);
        final factory = HexaMergeFactory(42, random, hexTopology, 2);
        final assembled = const GameAssembler().newGame(factory);
        for (var dir = 0; dir < hexTopology.directionCount; dir++) {
          assembled.engine.submit((direction: dir));
        }
        final before = assembled.engine.state;

        final codec = MergeStateMapper(hexTopology, random);
        final restored = codec.decode(codec.encode(before));

        expect(restored.score, before.score);
        expect(restored.target.value, before.target.value);
        expect(restored.targetReached, before.targetReached);
        expect(restored.sourceCursor, before.sourceCursor);
        expect(
          restored.board.occupied.map((k, v) => MapEntry(k, v.value)),
          before.board.occupied.map((k, v) => MapEntry(k, v.value)),
        );
      },
    );

    test(
      'should_round_trip_fit_state_with_placed_and_rotated_pieces_when_decoded',
      () {
        final level = FitLevelMapper(
          topologies,
          levelMapper,
        ).toLevel(readBundledLevel('hexa-fit', 1));
        final clock = _FakeClock(DateTime.utc(2026, 12, 4, 10, 0));
        final assembled = const GameAssembler().newGame(
          HexaFitFactory(level, clock),
        );
        final free = assembled.engine.state.freePieces;
        final piece = free.first;
        final anchor = assembled.engine.state.board.coordinates.firstWhere(
          (at) => assembled.engine.state.canPlace(piece.id, at),
        );
        assembled.engine.submit(PlaceFitPiece(piece.id, anchor));
        if (assembled.engine.state.freePieces.isNotEmpty) {
          assembled.engine.submit(
            RotateFitPiece(assembled.engine.state.freePieces.first.id, 1),
          );
        }
        final before = assembled.engine.state;

        final codec = FitStateMapper(hexTopology);
        final restored = codec.decode(codec.encode(before));

        expect(restored.moves, before.moves);
        expect(restored.board.occupied, before.board.occupied);
        expect(
          restored.freePieces.map((p) => p.id).toList(),
          before.freePieces.map((p) => p.id).toList(),
        );
        for (var i = 0; i < before.freePieces.length; i++) {
          expect(restored.freePieces[i].cells, before.freePieces[i].cells);
        }
      },
    );

    test(
      'should_round_trip_sort_state_with_stacks_and_counters_when_decoded',
      () {
        final level = SortLevelMapper(
          topologies,
          levelMapper,
        ).toLevel(readBundledLevel('hexa-sort', 1));
        final assembled = const GameAssembler().newGame(
          HexaSortFactory(level, Mulberry32(0)),
        );
        assembled.engine.submit((
          at: assembled.engine.state.board.coordinates[0],
        ));
        assembled.engine.submit((
          at: assembled.engine.state.board.coordinates[1],
        ));
        final before = assembled.engine.state;

        final codec = SortStateMapper(hexTopology);
        final restored = codec.decode(codec.encode(before));

        expect(restored.moves, before.moves);
        expect(restored.goals, before.goals);
        expect(restored.score, before.score);
        expect(restored.offered.tiles, before.offered.tiles);
        expect(
          restored.board.occupied.map((k, v) => MapEntry(k, v.tiles)),
          before.board.occupied.map((k, v) => MapEntry(k, v.tiles)),
        );
      },
    );
  });

  group('IVariantModule implementations', () {
    late AppDatabase db;
    late DriftSavedGameRepository savedRepo;
    final random = Mulberry32(0);
    final clock = _FakeClock(DateTime.utc(2026, 12, 4, 10, 0));
    final earlier = DateTime.utc(2026, 12, 4, 10, 0);
    final later = DateTime.utc(2026, 12, 4, 11, 0);

    HexaLinesModule linesModule() => HexaLinesModule(
      linesCatalog,
      random,
      hexTopology,
      4,
      LinesPresenter(hexTopology),
      LinesStateMapper(hexTopology, random, linesCatalog),
    );
    HexaMergeModule mergeModule() => HexaMergeModule(
      random,
      hexTopology,
      2,
      const MergePresenter(),
      MergeStateMapper(hexTopology, random),
    );
    HexaFitModule fitModule() => HexaFitModule(
      FitLevelMapper(topologies, levelMapper),
      clock,
      FitPresenter(hexTopology),
    );
    HexaSortModule sortModule() => HexaSortModule(
      SortLevelMapper(topologies, levelMapper),
      Mulberry32(0),
      const SortPresenter(),
    );

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      savedRepo = DriftSavedGameRepository(db);
    });
    tearDown(() => db.close());

    test('should_resume_the_lines_game_when_it_was_saved_via_sqlite', () async {
      final module = linesModule();
      final session = module.startSession('', 123);
      await savedRepo.save(session.save());

      final resumed = module.resumeSession(await savedRepo.load('hexa-lines'));

      expect(module.savesGames, isTrue);
      expect(resumed.view.board.cells.length, session.view.board.cells.length);
    });

    test('should_resume_the_merge_game_when_it_was_saved_via_sqlite', () async {
      final module = mergeModule();
      final session = module.startSession('', 456)
        ..submit(PlayerIntent.swipe(0));
      await savedRepo.save(session.save());

      final resumed = module.resumeSession(await savedRepo.load('hexa-merge'));

      expect(module.savesGames, isTrue);
      expect(resumed.view.stats, session.view.stats);
    });

    test('should_refuse_every_level_when_the_lines_module_checks_one', () {
      final module = linesModule();

      final accepted = module.checkLevel('{}');

      expect(accepted, isFalse);
    });

    test('should_refuse_every_level_when_the_merge_module_checks_one', () {
      final module = mergeModule();

      final accepted = module.checkLevel('{}');

      expect(accepted, isFalse);
    });

    test('should_accept_its_own_level_when_the_fit_module_checks_it', () {
      final module = fitModule();

      final accepted = module.checkLevel(readBundledLevel('hexa-fit', 1));

      expect(accepted, isTrue);
      expect(module.hasLevels, isTrue);
      expect(module.savesGames, isFalse);
    });

    test('should_refuse_a_sort_level_when_the_fit_module_checks_it', () {
      final module = fitModule();

      final accepted = module.checkLevel(readBundledLevel('hexa-sort', 1));

      expect(accepted, isFalse);
    });

    test('should_refuse_the_document_when_it_is_not_json', () {
      final module = fitModule();

      final accepted = module.checkLevel('not-json');

      expect(accepted, isFalse);
    });

    test('should_accept_its_own_level_when_the_sort_module_checks_it', () {
      final module = sortModule();

      final accepted = module.checkLevel(readBundledLevel('hexa-sort', 1));

      expect(accepted, isTrue);
      expect(module.hasLevels, isTrue);
      expect(module.savesGames, isFalse);
    });

    test('should_refuse_a_fit_level_when_the_sort_module_checks_it', () {
      final module = sortModule();

      final accepted = module.checkLevel(readBundledLevel('hexa-fit', 1));

      expect(accepted, isFalse);
    });

    test(
      'should_start_a_session_that_cannot_be_saved_when_a_fit_level_opens',
      () {
        final module = fitModule();

        final session = module.startSession(readBundledLevel('hexa-fit', 1), 0);

        expect(session.levelId, 'hexa-fit-001');
        expect(session.canBeSaved, isFalse);
      },
    );

    test(
      'should_start_a_session_that_cannot_be_saved_when_a_sort_level_opens',
      () {
        final module = sortModule();

        final session = module.startSession(
          readBundledLevel('hexa-sort', 1),
          0,
        );

        expect(session.levelId, 'hexa-sort-001');
        expect(session.canBeSaved, isFalse);
      },
    );

    test(
      'should_prefer_the_faster_record_when_fit_stars_and_moves_are_equal',
      () {
        final module = fitModule();

        final better = module.isBetter(
          (
            stats: const {'stars': 3, 'moves': 6, 'seconds': 20},
            achievedAt: later,
          ),
          (
            stats: const {'stars': 3, 'moves': 6, 'seconds': 30},
            achievedAt: earlier,
          ),
        );

        expect(better, isTrue);
      },
    );

    test('should_prefer_fewer_moves_when_sort_stars_are_equal', () {
      final module = sortModule();

      final better = module.isBetter(
        (stats: const {'stars': 3, 'moves': 12}, achievedAt: later),
        (stats: const {'stars': 3, 'moves': 15}, achievedAt: earlier),
      );

      expect(better, isTrue);
    });
  });

  group('IVariantModule.isBetter', () {
    final earlier = DateTime.utc(2026, 12, 4, 10, 0);
    final later = DateTime.utc(2026, 12, 4, 11, 0);
    final fitResults = <GameResult>[
      for (final stars in const [1, 3])
        for (final moves in const [6, 9])
          for (final seconds in const [20, 40])
            for (final at in [earlier, later])
              (
                stats: {'stars': stars, 'moves': moves, 'seconds': seconds},
                achievedAt: at,
              ),
    ];
    final sortResults = <GameResult>[
      for (final stars in const [1, 3])
        for (final moves in const [12, 15])
          for (final at in [earlier, later])
            (stats: {'stars': stars, 'moves': moves}, achievedAt: at),
    ];

    List<bool> orderOf(
      bool Function(GameResult, GameResult) isBetter,
      List<GameResult> results,
    ) => [
      for (final candidate in results)
        for (final best in results) isBetter(candidate, best),
    ];

    test(
      'should_order_results_like_the_level_progress_when_comparing_fit_results',
      () {
        final module = HexaFitModule(
          FitLevelMapper(topologies, levelMapper),
          _FakeClock(earlier),
          FitPresenter(hexTopology),
        );
        final progress = FitLevelProgress(
          FitLevelMapper(
            topologies,
            levelMapper,
          ).toLevel(readBundledLevel('hexa-fit', 1)),
        );

        final moduleOrder = orderOf(module.isBetter, fitResults);

        expect(moduleOrder, orderOf(progress.isBetter, fitResults));
      },
    );

    test('should_order_results_like_the_level_progress_when_comparing_sort_results', () {
      final module = HexaSortModule(
        SortLevelMapper(topologies, levelMapper),
        Mulberry32(0),
        const SortPresenter(),
      );
      final progress = SortLevelProgress(
        SortLevelMapper(
          topologies,
          levelMapper,
        ).toLevel(readBundledLevel('hexa-sort', 1)),
      );

      final moduleOrder = orderOf(module.isBetter, sortResults);

      expect(moduleOrder, orderOf(progress.isBetter, sortResults));
    });
  });
}

class _FakeClock implements IClock {
  _FakeClock(this._now);

  final DateTime _now;

  @override
  DateTime get now => _now;
}
