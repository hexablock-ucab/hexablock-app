import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'in_memory_ports.dart';

/// Controllable in-memory stub for [IConnectivity].
class FakeConnectivity implements IConnectivity {
  /// Creates a connectivity double, online by default.
  FakeConnectivity({this._online = true});

  bool _online;
  final List<void Function()> _listeners = [];

  /// Switches connectivity and notifies listeners when transitioning online.
  void setOnline(bool online) {
    final wasOnline = _online;
    _online = online;
    if (!wasOnline && online) {
      for (final listener in List.of(_listeners)) {
        listener();
      }
    }
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  void whenOnline(void Function() action) {
    _listeners.add(action);
  }
}

/// Stub for [IAccountGateway].
class FakeAccountGateway implements IAccountGateway {
  /// Next session returned by [register] or [signIn].
  AuthSession? nextSession;

  /// Error thrown when non-null.
  RemoteError? nextError;

  /// Credentials received by [register].
  final List<Credentials> registerCalls = [];

  /// Credentials received by [signIn].
  final List<Credentials> signInCalls = [];

  @override
  Future<AuthSession> register(Credentials credentials) async {
    registerCalls.add(credentials);
    if (nextError != null) {
      throw nextError!;
    }
    return nextSession ??
        AuthSession(
          '550e8400-e29b-41d4-a716-446655440000',
          credentials.username,
          'jwt-register-token',
          DateTime.utc(2026, 12, 11, 12),
        );
  }

  @override
  Future<AuthSession> signIn(Credentials credentials) async {
    signInCalls.add(credentials);
    if (nextError != null) {
      throw nextError!;
    }
    return nextSession ??
        AuthSession(
          '550e8400-e29b-41d4-a716-446655440000',
          'hexa_master',
          'jwt-signin-token',
          DateTime.utc(2026, 12, 11, 12),
        );
  }
}

/// Stub for [IProgressGateway].
class FakeProgressGateway implements IProgressGateway {
  /// Recorded sync calls in order.
  final List<({String gameId, List<ProgressRecord> local, String token})>
  calls = [];

  /// Custom handler per call; if null, echoes local records as authorized.
  Future<SyncAnswer> Function(
    String gameId,
    List<ProgressRecord> local,
    AuthSession session,
  )?
  handler;

  @override
  Future<SyncAnswer> sync(
    String gameId,
    List<ProgressRecord> local,
    AuthSession session,
  ) async {
    calls.add((
      gameId: gameId,
      local: List.unmodifiable(local),
      token: session.accessToken,
    ));
    if (handler != null) {
      return handler!(gameId, local, session);
    }
    return (authorized: true, merged: List<ProgressRecord>.unmodifiable(local));
  }
}

/// Stub for [ILevelGateway].
class FakeLevelGateway implements ILevelGateway {
  /// Recorded cursors passed to [fetchSince].
  final List<DateTime?> cursors = [];

  /// Page to return when [nextError] is null.
  LevelPage nextPage = (levels: const [], syncedAt: DateTime.utc(2026, 12, 8));

  /// Error thrown when non-null.
  RemoteError? nextError;

  @override
  Future<LevelPage> fetchSince(DateTime? cursor) async {
    cursors.add(cursor);
    if (nextError != null) {
      throw nextError!;
    }
    return nextPage;
  }
}

/// Stub for [ILeaderboardGateway].
class FakeLeaderboardGateway implements ILeaderboardGateway {
  /// Recorded fetch calls.
  final List<({String gameId, String levelId, int limit, int offset})> calls =
      [];

  /// Entries returned by [fetch].
  List<LeaderboardEntry> entries = const [];

  /// Failure thrown by [fetch] instead of answering.
  RemoteError? error;

  @override
  Future<List<LeaderboardEntry>> fetch(
    String gameId,
    String levelId,
    int limit,
    int offset,
  ) async {
    calls.add((gameId: gameId, levelId: levelId, limit: limit, offset: offset));
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return entries;
  }
}

/// Recording stub for [ISyncWithServerUseCase].
class RecordingServerSync implements ServerSync {
  /// Calls recorded (`includeAllGames` flag).
  final List<bool> calls = [];

  /// Status returned by [run].
  SyncStatus nextStatus = SyncStatus.synced;

  @override
  Future<SyncStatus> run({bool includeAllGames = false}) async {
    calls.add(includeAllGames);
    return nextStatus;
  }
}

/// Lightweight variant module double for Layer 2 sync tests.
class StubVariantModule implements IVariantModule {
  /// Creates a stub variant module.
  StubVariantModule(
    this._gameId, {
    required this._hasLevels,
    this._validDocuments,
  });

  final String _gameId;
  final bool _hasLevels;
  final Set<String>? _validDocuments;

  @override
  String get gameId => _gameId;

  @override
  String get nameKey => 'name.$_gameId';

  @override
  String get rulesKey => 'rules.$_gameId';

  @override
  bool get hasLevels => _hasLevels;

  @override
  bool get savesGames => !_hasLevels;

  @override
  bool checkLevel(String document) {
    if (!_hasLevels) {
      return false;
    }
    final valid = _validDocuments;
    return valid == null
        ? !document.contains('INVALID')
        : valid.contains(document);
  }

  @override
  int headlineOf(List<GameResult> records) => hasLevels
      ? records.fold(0, (sum, record) => sum + record.stats.stars)
      : records.first.stats.score;

  @override
  bool isBetter(GameResult candidate, GameResult best) {
    if (_hasLevels) {
      final stars =
          (candidate.stats['stars'] ?? 0) - (best.stats['stars'] ?? 0);
      if (stars != 0) {
        return stars > 0;
      }
      final moves =
          (candidate.stats['moves'] ?? 0) - (best.stats['moves'] ?? 0);
      if (moves != 0) {
        return moves < 0;
      }
      if (candidate.stats.containsKey('seconds') ||
          best.stats.containsKey('seconds')) {
        final seconds =
            (candidate.stats['seconds'] ?? 0) - (best.stats['seconds'] ?? 0);
        if (seconds != 0) {
          return seconds < 0;
        }
      }
      return candidate.achievedAt.isBefore(best.achievedAt);
    }
    final diff = (candidate.stats['score'] ?? 0) - (best.stats['score'] ?? 0);
    if (diff != 0) {
      return diff > 0;
    }
    return candidate.achievedAt.isBefore(best.achievedAt);
  }

  @override
  IPlayableSession startSession(String levelDocument, int seed) =>
      throw UnimplementedError();

  @override
  IPlayableSession resumeSession(
    SavedGame saved, [
    String levelDocument = '',
  ]) => throw UnimplementedError();
}

/// Testing API for [SyncWithServerUseCase].
class SyncTestApi {
  /// Builds the use case over fresh in-memory doubles.
  SyncTestApi() {
    registry
      ..register(StubVariantModule('hexa-lines', hasLevels: false))
      ..register(StubVariantModule('hexa-fit', hasLevels: true))
      ..register(StubVariantModule('hexa-sort', hasLevels: true))
      ..register(StubVariantModule('hexa-merge', hasLevels: false));
    player = CurrentPlayer(sessions, clock);
    final serverSync = ServerSync(
      LevelDownloader(levels, levelGateway, registry),
      GuestProgressMigration(progress, registry),
      GameProgressSync(progress, progressGateway),
      progress,
      registry,
      player,
      connectivity,
      listener,
    );
    useCase = SyncWithServerUseCase(serverSync);
  }

  /// Counts the syncs that ended.
  final CountingSyncListener listener = CountingSyncListener();

  /// Controllable clock.
  final FakeClock clock = FakeClock(DateTime.utc(2026, 12, 8, 12));

  /// In-memory session store.
  final InMemorySessionStore sessions = InMemorySessionStore();

  /// In-memory progress store.
  final InMemoryProgressRepository progress = InMemoryProgressRepository();

  /// In-memory level store.
  final InMemoryLevelRepository levels = InMemoryLevelRepository();

  /// Connectivity double.
  final FakeConnectivity connectivity = FakeConnectivity();

  /// Remote level gateway double.
  final FakeLevelGateway levelGateway = FakeLevelGateway();

  /// Remote progress gateway double.
  final FakeProgressGateway progressGateway = FakeProgressGateway();

  /// Registered variants.
  final VariantRegistry registry = VariantRegistry();

  /// Current player service.
  late final CurrentPlayer player;

  /// System under test.
  late final SyncWithServerUseCase useCase;

  /// Signs in as [userId] with a valid token.
  Future<void> givenSignedIn({
    String userId = 'user-1',
    String username = 'alice',
    String token = 'jwt-1',
  }) => sessions.keep(
    AuthSession(
      userId,
      username,
      token,
      clock.now.add(const Duration(days: 7)),
    ),
  );
}

/// Counts how often it is told that a sync ended.
class CountingSyncListener implements ISyncListener {
  /// The syncs that ended.
  int ended = 0;

  @override
  void onSyncEnded() => ended++;
}
