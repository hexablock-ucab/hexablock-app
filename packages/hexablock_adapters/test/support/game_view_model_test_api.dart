import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import 'disk_asset_reader.dart';

/// Testing API of the game view model (AGENTS.md §5).
///
/// The view model runs over the real use cases, the real Hexa Fit and Hexa
/// Merge modules and the real drift repositories on an in-memory database;
/// the levels are the bundled files of the app.
class GameViewModelTestApi {
  /// Wires the graph; [dispose] closes the database.
  GameViewModelTestApi() {
    final topology = HexTopology();
    final topologies = TopologyRegistry()..register(topology);
    final random = Mulberry32(7);
    final registry = VariantRegistry()
      ..register(
        HexaFitModule(
          FitLevelMapper(topologies, const LevelMapper()),
          _clock,
          FitPresenter(topology),
        ),
      )
      ..register(
        HexaMergeModule(
          random,
          topology,
          2,
          const MergeScoringPolicy(),
          SlideMergeRule<NumberTile>(),
          const MergePresenter(),
          MergeStateMapper(topology, random),
        ),
      );
    final levels = DriftLevelRepository(
      const DiskAssetReader('../../app'),
      _database,
      const LevelMapper(),
    );
    final savedGames = DriftSavedGameRepository(_database);
    final progress = DriftProgressRepository(
      _database,
      const ProgressRowMapper(),
      variants: registry,
    );
    final player = CurrentPlayer(
      SecureSessionStore(_NoSecureStorage()),
      _clock,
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
      _clock,
      player,
      sessions,
    );
    final startGame = StartGameUseCase(starter);
    _game = GameViewModel(
      startGame,
      ContinueGameUseCase(
        savedGames,
        levels,
        LevelCatalogs(levels),
        registry,
        player,
        sessions,
        starter,
      ),
      RetryGameUseCase(sessions, starter),
      PlayNextLevelUseCase(sessions, LevelCatalogs(levels), starter),
      LeaveGameUseCase(sessions, savedGames, GameKeeper(sessions, savedGames)),
      ApplyMoveUseCase(
        sessions,
        GameClosing(
          sessions,
          results,
          savedGames,
          LevelCatalogs(levels),
          player,
          _clock,
        ),
      ),
      CanApplyMoveUseCase(sessions),
      PreviewRowsUseCase(sessions),
      UndoMoveUseCase(sessions),
      RedoMoveUseCase(sessions),
      PauseGameUseCase(sessions, GameKeeper(sessions, savedGames)),
      ResumeGameUseCase(sessions),
      sync: _sync,
    );
  }

  final AppDatabase _database = AppDatabase(NativeDatabase.memory());
  final IClock _clock = _StillClock();
  final _CountingSync _sync = _CountingSync();
  late final GameViewModel _game;

  /// Closes the database.
  Future<void> dispose() => _database.close();

  /// The player played [gameId] (at [levelId] for a level game) and left.
  Future<void> givenPlayedAndLeft(String gameId, {String levelId = ''}) async {
    await _game.start(gameId, levelId);
    await _game.leave();
  }

  /// The player played Hexa Merge until a tile moved, and left.
  Future<void> givenAMergeGameLeftHalfway() async {
    await _game.start('hexa-merge', '');
    for (var way = 0; way < 6 && !_game.view!.canUndo; way++) {
      await _game.apply(PlayerIntent.swipe(way));
    }
    await _game.leave();
  }

  /// The player starts a new game of [gameId].
  Future<bool> whenThePlayerStarts(String gameId) => _game.start(gameId, '');

  /// The progress was sent [times] times.
  void thenTheProgressWasSent(int times) => expect(_sync.runs, times);

  /// The player continues [gameId] from the home screen.
  Future<bool> whenThePlayerContinues(String gameId) =>
      _game.continueGame(gameId);

  /// The active session sends an update with [notice] and [rejection].
  void whenTheSessionSends(Notice notice, {String rejection = ''}) {
    _game.onSessionUpdated(
      SessionUpdate(
        SessionView(
          BoardView(const []),
          const [],
          const [],
          PhaseKind.playing,
          false,
          false,
          false,
          0,
          TrayUse.none,
          const [],
        ),
        const [],
        rejection,
        notice,
      ),
    );
  }

  /// The notice on screen is [key] with [args].
  void thenTheNoticeIs(String key, Map<String, Object> args) {
    expect([_game.noticeKey, _game.noticeArgs], [key, args]);
  }

  /// The game screen plays [gameId] at [levelId] (empty for endless).
  void thenPlaying(String gameId, {String levelId = ''}) {
    expect([_game.gameId, _game.levelId], [gameId, levelId]);
    expect(_game.view, isNotNull);
  }

  /// Starts [gameId] at [levelId] in Arrange.
  Future<void> givenStarted(String gameId, {String levelId = ''}) async {
    await _game.start(gameId, levelId);
  }

  /// Applies [intent] in Arrange.
  Future<void> givenApplied(PlayerIntent intent) => _game.apply(intent);

  /// Queries whether piece [slot] fits on [cell].
  bool whenCheckingPieceFitsAt(int slot, List<int> cell) =>
      _game.pieceFitsAt(slot, cell);

  /// Queries whether a swipe in [direction] changes the board.
  bool whenCheckingSwipeMoves(int direction) => _game.swipeMoves(direction);

  /// Queries whether a placed piece can be lifted from [cell].
  bool whenCheckingCanLiftAt(List<int> cell) => _game.canLiftPieceAt(cell);
}

class _CountingSync implements ISyncWithServerUseCase {
  int runs = 0;

  @override
  Future<SyncStatus> execute({bool includeAllGames = false}) async {
    runs++;
    return SyncStatus.synced;
  }
}

class _StillClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 8, 12);
}

class _NoSecureStorage implements ISecureStorage {
  @override
  Future<bool> contains(String key) async => false;

  @override
  Future<String> read(String key) async => throw StateError('no key $key');

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> delete(String key) async {}
}
