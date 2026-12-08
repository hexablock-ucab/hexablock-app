import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';
import '../support/random_mother.dart';

class _FixedClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 8);
}

class _BundledAssetReader implements IAssetReader {
  @override
  Future<String> readText(String assetPath) async {
    final parts = assetPath.split('/');
    final gameId = parts[parts.length - 2];
    final file = parts.last;
    return LevelFileMother.bundled(gameId)[file]!;
  }
}

GameViewModel _buildViewModel(AppDatabase db) {
  final clock = _FixedClock();
  final random = RandomMother.seeded();
  final hex = HexTopology();
  final topologies = TopologyRegistry()..register(hex);
  const levelMapper = LevelMapper();
  final catalog = defaultLinesCatalog(hex);
  final registry = VariantRegistry()
    ..register(
      HexaLinesModule(
        catalog,
        random,
        hex,
        4,
        const LinesPresenter(),
        LinesStateMapper(hex, random, catalog),
      ),
    )
    ..register(
      HexaFitModule(
        FitLevelMapper(topologies, levelMapper),
        clock,
        const FitPresenter(),
      ),
    );
  final levels = DriftLevelRepository(_BundledAssetReader(), db, levelMapper);
  final savedGames = DriftSavedGameRepository(db);
  final progress = DriftProgressRepository(
    db,
    const ProgressRowMapper(),
    variants: registry,
  );
  final sessions = SessionManager();
  final player = CurrentPlayer(_EmptySessionStore(), clock);
  final startGame = StartGameUseCase(
    registry,
    levels,
    progress,
    savedGames,
    clock,
    player,
    sessions,
  );
  return GameViewModel(
    startGame,
    ContinueGameUseCase(savedGames, registry, sessions, startGame),
    RetryGameUseCase(sessions, startGame),
    PlayNextLevelUseCase(sessions, levels, startGame),
    LeaveGameUseCase(sessions, savedGames),
    ApplyMoveUseCase(sessions, progress, savedGames, levels, player, clock),
    CanApplyMoveUseCase(sessions),
    UndoMoveUseCase(sessions),
    RedoMoveUseCase(sessions),
    PauseGameUseCase(sessions, savedGames),
    ResumeGameUseCase(sessions),
  );
}

class _EmptySessionStore implements ISessionStore {
  @override
  Future<bool> hasSession() async => false;

  @override
  Future<AuthSession> current() => throw StateError('no session');

  @override
  Future<void> keep(AuthSession session) async {}

  @override
  Future<void> clear() async {}
}

void main() {
  test('should_answer_piece_fit_and_lift_queries_through_the_engine_when_a_session_is_active', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final vm = _buildViewModel(db);

    expect(vm.pieceFitsAt(0, const [0, 0]), isFalse);
    await vm.start('hexa-lines', '');
    final linesSlot = vm.view!.tray.first.slot;
    final fitsCenterInLines = vm.pieceFitsAt(linesSlot, const [0, 0]);
    final fitsOffBoardInLines = vm.pieceFitsAt(linesSlot, const [9, 9]);
    await vm.apply(PlayerIntent.drop(linesSlot, const [0, 0]));
    final canLiftInLines = vm.canLiftPieceAt(const [0, 0]);

    await vm.start('hexa-fit', 'hexa-fit-001');
    final fitsCenterInFit = vm.pieceFitsAt(0, const [0, 0]);
    await vm.apply(PlayerIntent.drop(0, const [0, 0]));
    final coveredCell = vm.view!.board.cells
        .firstWhere((c) => c.fills.isNotEmpty)
        .position;
    final canLiftInFit = vm.canLiftPieceAt(coveredCell);

    expect(fitsCenterInLines, isTrue);
    expect(fitsOffBoardInLines, isFalse);
    expect(canLiftInLines, isFalse);
    expect(fitsCenterInFit, isTrue);
    expect(canLiftInFit, isTrue);
  });
}
