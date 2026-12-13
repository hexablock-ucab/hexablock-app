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
    test('should_round_trip_lines_state_and_random_sequence_when_encoded_and_decoded', () {
      final random = Mulberry32(77);
      final factory = HexaLinesFactory(
        linesCatalog,
        77,
        random,
        hexTopology,
        4,
        const LinesScoringPolicy(),
        LineClearRule<TileColor>(),
      );
      final original = const GameAssembler().newGame(factory);
      final initial = original.engine.state;
      final slot = initial.offered.keys.first;
      final anchor = initial.board.coordinates.firstWhere(
        (at) => initial.canPlace(slot, at),
      );
      original.engine.submit((slot: slot, at: anchor));
      final before = original.engine.state;

      final codec = LinesStateMapper(hexTopology, random, linesCatalog);
      final restored = codec.decode(codec.encode(before));
      final resumed = const GameAssembler().resumeGame(factory, restored);

      expect(restored.score, before.score);
      expect(restored.streak, before.streak);
      expect(restored.sourceCursor, before.sourceCursor);
      expect(restored.board.occupied, before.board.occupied);
      expect(restored.offered.keys, before.offered.keys);
      expect(restored.cellsPlacedLastMove, before.cellsPlacedLastMove);
      expect(restored.linesClearedLastMove, before.linesClearedLastMove);

      // Clearing the remaining tray pieces triggers a refill with the exact
      // same random sequence on both engines.
      for (final remainingSlot in List.of(before.offered.keys)) {
        final target = original.engine.state.board.coordinates.firstWhere(
          (at) => original.engine.state.canPlace(remainingSlot, at),
        );
        original.engine.submit((slot: remainingSlot, at: target));
        resumed.engine.submit((slot: remainingSlot, at: target));
      }
      expect(
        resumed.engine.state.sourceCursor,
        original.engine.state.sourceCursor,
      );
      for (var i = 0; i < 3; i++) {
        expect(
          resumed.engine.state.offered[i]?.cells,
          original.engine.state.offered[i]?.cells,
        );
        expect(
          resumed.engine.state.offered[i]?.color,
          original.engine.state.offered[i]?.color,
        );
      }
    });

    test('should_round_trip_merge_state_and_random_sequence_when_encoded_and_decoded', () {
      final random = Mulberry32(42);
      final factory = HexaMergeFactory(
        42,
        random,
        hexTopology,
        2,
        const MergeScoringPolicy(),
        SlideMergeRule<NumberTile>(),
      );
      final original = const GameAssembler().newGame(factory);
      for (var dir = 0; dir < hexTopology.directionCount; dir++) {
        original.engine.submit((direction: dir));
      }
      final before = original.engine.state;

      final codec = MergeStateMapper(hexTopology, random);
      final restored = codec.decode(codec.encode(before));
      final resumed = const GameAssembler().resumeGame(factory, restored);

      expect(restored.score, before.score);
      expect(restored.target.value, before.target.value);
      expect(restored.targetReached, before.targetReached);
      expect(restored.sourceCursor, before.sourceCursor);
      expect(
        restored.board.occupied.map((k, v) => MapEntry(k, v.value)),
        before.board.occupied.map((k, v) => MapEntry(k, v.value)),
      );

      // Subsequent swipes spawn the exact same tiles at the exact same cells.
      for (var dir = 0; dir < hexTopology.directionCount; dir++) {
        original.engine.submit((direction: dir));
        resumed.engine.submit((direction: dir));
      }
      expect(resumed.engine.state.score, original.engine.state.score);
      expect(
        resumed.engine.state.sourceCursor,
        original.engine.state.sourceCursor,
      );
      expect(
        resumed.engine.state.board.occupied.map((k, v) => MapEntry(k, v.value)),
        original.engine.state.board.occupied.map(
          (k, v) => MapEntry(k, v.value),
        ),
      );
    });

    test(
      'should_round_trip_fit_state_time_and_undo_redo_history_when_decoded',
      () {
        final level = FitLevelMapper(
          topologies,
          levelMapper,
        ).toLevel(readBundledLevel('hexa-fit', 1));
        final clock = _FakeClock(DateTime.utc(2026, 12, 4, 10, 0));
        final factory = HexaFitFactory(level, clock);
        final assembled = const GameAssembler().newGame(factory);
        final piece = assembled.engine.state.freePieces.first;
        final anchor = assembled.engine.state.board.coordinates.firstWhere(
          (at) => assembled.engine.state.canPlace(piece.id, at),
        );
        assembled.engine.submit(PlaceFitPiece(piece.id, anchor));
        clock.advance(const Duration(seconds: 17));
        final nextFree = assembled.engine.state.freePieces.first;
        assembled.engine.submit(RotateFitPiece(nextFree.id, 2));
        assembled.capabilities.undo();
        final before = assembled.engine.state;

        final codec = FitStateMapper(hexTopology);
        final payload = codec.encodeSession(
          before,
          elapsed: (assembled.capabilities.timer! as GameStopwatch<FitState>)
              .elapsed,
          past:
              (assembled.capabilities.redoable!
                      as RedoableSnapshotHistory<FitState, FitSnapshot>)
                  .past,
          future:
              (assembled.capabilities.redoable!
                      as RedoableSnapshotHistory<FitState, FitSnapshot>)
                  .future,
        );
        final decoded = codec.decodeSession(payload);
        final restored = decoded.state;

        expect(restored.moves, before.moves);
        expect(decoded.elapsed, const Duration(seconds: 17));
        expect(decoded.past, hasLength(1));
        expect(decoded.future, hasLength(1));
        expect(restored.placements, before.placements);
        expect(restored.board.occupied, before.board.occupied);
        expect(
          restored.freePieces.map((p) => p.id).toList(),
          before.freePieces.map((p) => p.id).toList(),
        );
        for (var i = 0; i < before.pieces.length; i++) {
          expect(restored.pieces[i].cells, before.pieces[i].cells);
        }

        // Resuming the decoded session restores both undo and redo behavior.
        final resumedClock = _FakeClock(DateTime.utc(2026, 12, 4, 11, 0));
        final resumed = const GameAssembler().resumeGame(
          HexaFitFactory.resumed(
            level,
            resumedClock,
            elapsed: decoded.elapsed,
            past: decoded.past,
            future: decoded.future,
          ),
          restored,
        );
        resumedClock.advance(const Duration(seconds: 5));
        expect(resumed.capabilities.elapsedSeconds, 22);
        expect(resumed.capabilities.canUndo, isTrue);
        expect(resumed.capabilities.canRedo, isTrue);
        expect(resumed.capabilities.redo(), isTrue);
        expect(
          resumed.engine.state.freePieces.first.cells,
          nextFree.rotated(2).cells,
        );
      },
    );

    test('should_truncate_only_the_total_time_when_a_fit_game_is_saved_and_resumed', () {
      // The example of FIT-5: 40.6 s, away, 20.7 s more, counted as 61 s.
      final clock = _FakeClock(DateTime.utc(2026, 12, 8, 10, 0));
      final module = HexaFitModule(
        FitLevelMapper(topologies, levelMapper),
        clock,
        FitPresenter(hexTopology),
      );
      final document = readBundledLevel('hexa-fit', 1);
      final session = module.startSession(document, 1);
      session.submit(PlayerIntent.rotate(session.view.tray.first.slot));
      clock.advance(const Duration(milliseconds: 40600));
      session.pause();
      final saved = session.save();
      clock.advance(const Duration(seconds: 30));

      final resumed = module.resumeSession(saved, document);

      clock.advance(const Duration(milliseconds: 20700));
      expect(resumed.view.elapsedSeconds, 61);
    });

    test('should_refuse_a_sort_save_when_it_offers_one_stack_as_before_the_tray_of_three', () {
      final level = SortLevelMapper(
        topologies,
        levelMapper,
      ).toLevel(readBundledLevel('hexa-sort', 1));
      final codec = SortStateMapper(hexTopology, level.trayFrom(Mulberry32(0)));
      const oldFormat =
          '{"cells":[[0,0]],"stacks":[],"offered":["red"],'
          '"cursor":0,"goals":0,"moves":0,"score":0}';

      SortState decoding() => codec.decode(oldFormat);

      expect(
        decoding,
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'sort-state',
          ),
        ),
      );
    });

    test(
      'should_round_trip_sort_state_and_seeded_tray_sequence_when_decoded',
      () {
        final level = SortLevelMapper(
          topologies,
          levelMapper,
        ).toLevel(readBundledLevel('hexa-sort', 1));
        final random = Mulberry32(0);
        final factory = HexaSortFactory(
          level,
          random,
          const SortScoringPolicy(),
          const CascadeTransferRule(),
        );
        final original = const GameAssembler().newGame(factory);
        original.engine.submit((
          slot: 0,
          at: original.engine.state.board.coordinates[0],
        ));
        original.engine.submit((
          slot: 2,
          at: original.engine.state.board.coordinates[1],
        ));
        final before = original.engine.state;

        final codec = SortStateMapper(hexTopology, level.trayFrom(random));
        final restored = codec.decode(codec.encode(before));
        final resumed = const GameAssembler().resumeGame(factory, restored);

        expect(restored.moves, before.moves);
        expect(restored.goals, before.goals);
        expect(restored.score, before.score);
        expect(restored.sourceCursor, before.sourceCursor);
        expect(restored.tray.capacity, 3);
        expect(restored.offered.keys, [1]);
        expect(restored.offered[1]!.tiles, before.offered[1]!.tiles);
        expect(
          restored.board.occupied.map((k, v) => MapEntry(k, v.tiles)),
          before.board.occupied.map((k, v) => MapEntry(k, v.tiles)),
        );

        // The next 4 moves use the last stack and a refilled tray: both
        // games offer the same stacks and keep the same cursor.
        for (var i = 2; i < 6; i++) {
          final target = original.engine.state.board.coordinates[i];
          final slot = original.engine.state.offered.keys.first;
          original.engine.submit((slot: slot, at: target));
          resumed.engine.submit((slot: slot, at: target));
          expect(
            resumed.engine.state.offered.map((k, v) => MapEntry(k, v.tiles)),
            original.engine.state.offered.map((k, v) => MapEntry(k, v.tiles)),
          );
          expect(
            resumed.engine.state.sourceCursor,
            original.engine.state.sourceCursor,
          );
        }
      },
    );
  });

  group(
    'IVariantModule implementations and multi-variant SQLite integration',
    () {
      test('should_save_and_resume_all_four_variants_without_overwriting_each_other_when_stored_in_sqlite', () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final clock = _FakeClock(DateTime.utc(2026, 12, 8, 10, 0));
        final random = Mulberry32(0);
        final registry = VariantRegistry()
          ..register(
            HexaLinesModule(
              linesCatalog,
              random,
              hexTopology,
              4,
              const LinesScoringPolicy(),
              LineClearRule<TileColor>(),
              LinesPresenter(hexTopology, LineClearRule<TileColor>()),
              LinesStateMapper(hexTopology, random, linesCatalog),
            ),
          )
          ..register(
            HexaFitModule(
              FitLevelMapper(topologies, levelMapper),
              clock,
              FitPresenter(hexTopology),
            ),
          )
          ..register(
            HexaSortModule(
              SortLevelMapper(topologies, levelMapper),
              random,
              const SortScoringPolicy(),
              const CascadeTransferRule(),
              const SortPresenter(),
            ),
          )
          ..register(
            HexaMergeModule(
              random,
              hexTopology,
              2,
              const MergeScoringPolicy(),
              SlideMergeRule<NumberTile>(),
              const MergePresenter(),
              MergeStateMapper(hexTopology, random),
            ),
          );

        final levels = DriftLevelRepository(
          const DiskAssetReader(),
          db,
          levelMapper,
        );
        final savedGames = DriftSavedGameRepository(db);
        final progress = DriftProgressRepository(
          db,
          const ProgressRowMapper(),
          variants: registry,
        );
        final player = CurrentPlayer(
          SecureSessionStore(_InMemorySecureStorage()),
          clock,
        );
        final sessions = SessionManager();
        final results = BestResults(progress);
        final starter = GameStarter(
          registry,
          levels,
          LevelCatalogs(levels),
          progress,
          results,
          savedGames,
          clock,
          player,
          sessions,
        );
        final startGame = StartGameUseCase(starter);
        final continueGame = ContinueGameUseCase(
          savedGames,
          levels,
          LevelCatalogs(levels),
          registry,
          player,
          sessions,
          starter,
        );
        final leaveGame = LeaveGameUseCase(
          sessions,
          savedGames,
          GameKeeper(sessions, savedGames),
        );
        final pauseGame = PauseGameUseCase(
          sessions,
          GameKeeper(sessions, savedGames),
        );
        final applyMove = ApplyMoveUseCase(
          sessions,
          GameClosing(
            sessions,
            results,
            savedGames,
            LevelCatalogs(levels),
            player,
            clock,
          ),
        );
        final listGames = ListGamesUseCase(
          registry,
          progress: progress,
          savedGames: savedGames,
          player: player,
        );
        final listLevels = ListLevelsUseCase(
          LevelCatalogs(levels),
          progress,
          player,
          savedGames: savedGames,
        );
        final listener = _NoopListener();

        // 1. Play Sort level 1, make 2 moves, and leave.
        await startGame.execute('hexa-sort', 'hexa-sort-001', listener);
        final sortCells = sessions.active.view.board.cells;
        await applyMove.execute(PlayerIntent.drop(0, sortCells[0].position));
        await applyMove.execute(PlayerIntent.drop(1, sortCells[1].position));
        final sortMovesBeforeLeave = [
          for (final stat in sessions.active.view.stats)
            (stat.labelKey, stat.value),
        ];
        final sortTrayBeforeLeave = sessions.active.view.tray.single.cells;
        await leaveGame.execute();

        // 2. Play Fit level 1, place a piece, advance clock, pause, and leave.
        await startGame.execute('hexa-fit', 'hexa-fit-001', listener);
        final fitPiece = sessions.active.view.tray.first;
        for (final cell in sessions.active.view.board.cells) {
          await applyMove.execute(
            PlayerIntent.drop(fitPiece.slot, cell.position),
          );
          if (sessions.active.view.canUndo) {
            break;
          }
        }
        clock.advance(const Duration(seconds: 11));
        await pauseGame.execute();
        await leaveGame.execute();

        // 3. Play Lines, place a piece, leave; play Merge, swipe, leave.
        await startGame.execute('hexa-lines', '', listener);
        for (final cell in sessions.active.view.board.cells) {
          await applyMove.execute(PlayerIntent.drop(0, cell.position));
          if (sessions.active.hasMoves) {
            break;
          }
        }
        await leaveGame.execute();
        await startGame.execute('hexa-merge', '', listener);
        for (var way = 0; !sessions.active.hasMoves && way < 6; way++) {
          await applyMove.execute(PlayerIntent.swipe(way));
        }
        await leaveGame.execute();

        // All four variants report a saved game independently.
        final summaries = await listGames.execute();
        expect(summaries.every((g) => g.hasSavedGame), isTrue);
        expect(
          summaries.firstWhere((g) => g.gameId == 'hexa-fit').savedLevelId,
          'hexa-fit-001',
        );
        expect(
          summaries.firstWhere((g) => g.gameId == 'hexa-sort').savedLevelId,
          'hexa-sort-001',
        );
        final sortLevels = await listLevels.execute('hexa-sort');
        expect(sortLevels.first.hasSavedGame, isTrue);

        // Resume Sort directly even though Merge was played last.
        final resumedSort = await continueGame.execute('hexa-sort', listener);
        expect(resumedSort.gameId, 'hexa-sort');
        expect(resumedSort.levelId, 'hexa-sort-001');
        expect([
          for (final stat in resumedSort.view.stats)
            (stat.labelKey, stat.value),
        ], sortMovesBeforeLeave);
        expect(resumedSort.view.tray.single.cells, sortTrayBeforeLeave);
        await leaveGame.execute();

        // Resume Fit directly and verify elapsed time & undo history survived.
        final resumedFit = await continueGame.execute('hexa-fit', listener);
        expect(resumedFit.gameId, 'hexa-fit');
        expect(resumedFit.levelId, 'hexa-fit-001');
        expect(resumedFit.view.elapsedSeconds, 11);
        expect(resumedFit.view.canUndo, isTrue);
        await leaveGame.execute();
      });

      test('should_validate_levels_and_support_saving_when_using_fit_and_sort_modules', () {
        final clock = _FakeClock(DateTime.utc(2026, 12, 4, 10, 0));
        final fitModule = HexaFitModule(
          FitLevelMapper(topologies, levelMapper),
          clock,
          FitPresenter(hexTopology),
        );
        final sortModule = HexaSortModule(
          SortLevelMapper(topologies, levelMapper),
          Mulberry32(0),
          const SortScoringPolicy(),
          const CascadeTransferRule(),
          const SortPresenter(),
        );

        final fitDoc = readBundledLevel('hexa-fit', 1);
        final sortDoc = readBundledLevel('hexa-sort', 1);

        expect(fitModule.hasLevels, isTrue);
        expect(fitModule.savesGames, isTrue);
        expect(fitModule.checkLevel(fitDoc), isTrue);
        expect(fitModule.checkLevel(sortDoc), isFalse);
        expect(fitModule.checkLevel('not-json'), isFalse);

        expect(sortModule.hasLevels, isTrue);
        expect(sortModule.savesGames, isTrue);
        expect(sortModule.checkLevel(sortDoc), isTrue);
        expect(sortModule.checkLevel(fitDoc), isFalse);

        final fitSession = fitModule.startSession(fitDoc, 0);
        expect(fitSession.levelId, 'hexa-fit-001');
        expect(fitSession.canBeSaved, isTrue);
        final fitSaved = fitSession.save();
        expect(fitSaved.levelId, 'hexa-fit-001');
        final fitResumed = fitModule.resumeSession(fitSaved, fitDoc);
        expect(fitResumed.levelId, 'hexa-fit-001');

        final sortSession = sortModule.startSession(sortDoc, 0);
        expect(sortSession.levelId, 'hexa-sort-001');
        expect(sortSession.canBeSaved, isTrue);
        final sortSaved = sortSession.save();
        expect(sortSaved.levelId, 'hexa-sort-001');
        final sortResumed = sortModule.resumeSession(sortSaved, sortDoc);
        expect(sortResumed.levelId, 'hexa-sort-001');
      });
    },
  );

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
        const SortScoringPolicy(),
        const CascadeTransferRule(),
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

  DateTime _now;

  @override
  DateTime get now => _now;

  void advance(Duration delta) {
    _now = _now.add(delta);
  }
}

class _InMemorySecureStorage implements ISecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<bool> contains(String key) async => _values.containsKey(key);

  @override
  Future<String> read(String key) async =>
      _values[key] ?? (throw StateError('missing key $key'));

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

class _NoopListener implements ISessionListener {
  @override
  void onSessionUpdated(SessionUpdate update) {}
}
