import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Controllable UTC clock double for Layer 2 tests.
class FakeClock implements IClock {
  /// Starts at [initial] (defaults to 2026-12-04T12:00:00Z).
  FakeClock([DateTime? initial])
    : _now = initial ?? DateTime.utc(2026, 12, 4, 12);

  DateTime _now;

  @override
  DateTime get now => _now;

  /// Advances the clock by [duration].
  void advance(Duration duration) {
    _now = _now.add(duration);
  }
}

/// The TestRandomSource generator: the implementation of [IRandomSource], a
/// technical detail kept out of the domain (ADR-0011, assignment §3.2).
///
/// Its state is one 32-bit word, and every operation is masked to 32 bits
/// because Dart integers are 64-bit. The sequence is fixed by the shared
/// test vector of `docs/domain-model.md` §9 (MD-10). The composition root
/// creates one; [seeded] and [atState] answer new sources of the same
/// algorithm.
// Adapted from: TestRandomSource, Tommy Ettinger, https://gist.github.com/tommyettinger/46a874533244883189143505d203312c
final class TestRandomSource implements IRandomSource {
  /// A source at [state]; refuses a state outside `0 .. 2^32 - 1`.
  TestRandomSource(int state) : _state = state {
    if (state < 0 || state > _mask32) {
      throw InvalidValueError(
        'The random state must be in 0..4294967295, got $state.',
        'random-state',
      );
    }
  }

  static const int _mask32 = 0xFFFFFFFF;
  static const int _range = 0x100000000;
  static const int _increment = 0x6D2B79F5;

  final int _state;

  @override
  int get state => _state;

  @override
  Draw<int> next() {
    final advanced = (_state + _increment) & _mask32;
    var t = advanced;
    t = _imul32(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul32(t ^ (t >>> 7), t | 61)) & _mask32;
    return (
      value: (t ^ (t >>> 14)) & _mask32,
      next: TestRandomSource(advanced),
    );
  }

  @override
  Draw<int> nextBelow(int bound) {
    if (bound < 1 || bound > _range) {
      throw ArgumentError.value(bound, 'bound', 'must be in 1..2^32');
    }
    // Values at or above `limit` would make the low remainders more likely.
    final limit = (_range ~/ bound) * bound;
    var draw = next();
    while (draw.value >= limit) {
      draw = draw.next.next();
    }
    return (value: draw.value % bound, next: draw.next);
  }

  @override
  IRandomSource seeded(int seed) => TestRandomSource(seed);

  @override
  IRandomSource atState(int state) => TestRandomSource(state);

  /// The low 32 bits of `a * b`, like JavaScript's `Math.imul`, computed in
  /// 16-bit halves so no partial product leaves the exact integer range
  /// (also on the web, where integers are doubles).
  static int _imul32(int a, int b) {
    final low = (a & _mask32) * (b & 0xFFFF);
    final high = ((a & _mask32) * ((b >>> 16) & 0xFFFF)) & 0xFFFF;
    return (low + (high << 16)) & _mask32;
  }
}

/// Recording listener double for [ISessionListener].
class RecordingSessionListener implements ISessionListener {
  /// All updates received, in order.
  final List<SessionUpdate> updates = [];

  @override
  void onSessionUpdated(SessionUpdate update) {
    updates.add(update);
  }
}

/// In-memory stub for [IProgressRepository].
class InMemoryProgressRepository implements IProgressRepository {
  final Map<ProgressOwner, Map<String, Map<String, ProgressRecord>>> _records =
      {};
  final Map<ProgressOwner, Set<String>> _pending = {};

  @override
  Future<bool> hasBest(
    ProgressOwner owner,
    String gameId,
    String levelId,
  ) async => _records[owner]?[gameId]?.containsKey(levelId) ?? false;

  @override
  Future<ProgressRecord> bestOf(
    ProgressOwner owner,
    String gameId,
    String levelId,
  ) async =>
      _records[owner]?[gameId]?[levelId] ??
      (throw StateError('no best for $gameId/$levelId'));

  @override
  Future<List<ProgressRecord>> allOf(
    ProgressOwner owner,
    String gameId,
  ) async => List.unmodifiable(_records[owner]?[gameId]?.values ?? const []);

  @override
  Future<bool> saveWhen(
    ProgressOwner owner,
    ProgressRecord record,
    bool Function(ProgressRecord stored) replaces,
  ) async {
    final stored = _records[owner]?[record.gameId]?[record.levelId];
    if (stored != null && !replaces(stored)) {
      return false;
    }
    _records
            .putIfAbsent(owner, () => {})
            .putIfAbsent(record.gameId, () => {})[record.levelId] =
        record;
    _pending.putIfAbsent(owner, () => {}).add(record.gameId);
    return true;
  }

  @override
  Future<void> replaceAll(
    ProgressOwner owner,
    String gameId,
    List<ProgressRecord> records,
  ) async {
    final gameMap = _records.putIfAbsent(owner, () => {})[gameId] = {};
    for (final record in records) {
      gameMap[record.levelId] = record;
    }
  }

  @override
  Future<void> discardAll(ProgressOwner owner, String gameId) async {
    _records[owner]?.remove(gameId);
  }

  @override
  Future<List<String>> pendingGames(ProgressOwner owner) async =>
      List.unmodifiable(_pending[owner] ?? const []);

  @override
  Future<void> clearPending(ProgressOwner owner, String gameId) async {
    _pending[owner]?.remove(gameId);
  }
}

/// In-memory stub for [ILevelRepository].
class InMemoryLevelRepository implements ILevelRepository {
  final Map<String, List<LevelDocument>> _bundled = {};
  final Map<String, List<LevelDocument>> _downloaded = {};
  DateTime? _cursor;

  /// Seeds bundled [documents] for [gameId].
  void seedBundled(String gameId, List<LevelDocument> documents) {
    _bundled[gameId] = List.of(documents);
  }

  /// Seeds downloaded [documents] for [gameId].
  void seedDownloaded(String gameId, List<LevelDocument> documents) {
    _downloaded[gameId] = List.of(documents);
  }

  @override
  Future<LevelCatalog> bundled(String gameId) async => LevelCatalog(gameId, [
    for (final doc in _bundled[gameId] ?? const <LevelDocument>[]) doc.header,
  ]);

  @override
  Future<LevelCatalog> downloaded(String gameId) async => LevelCatalog(gameId, [
    for (final doc in _downloaded[gameId] ?? const <LevelDocument>[])
      doc.header,
  ]);

  @override
  Future<String> documentOf(LevelHeader header) async {
    for (final list in [
      _downloaded[header.gameId] ?? const <LevelDocument>[],
      _bundled[header.gameId] ?? const <LevelDocument>[],
    ]) {
      for (final doc in list) {
        if (doc.header.id == header.id &&
            doc.header.version == header.version) {
          return doc.document;
        }
      }
    }
    throw StateError('no document for ${header.id} v${header.version}');
  }

  @override
  Future<void> store(List<LevelDocument> levels) async {
    for (final doc in levels) {
      _downloaded.putIfAbsent(doc.header.gameId, () => []).add(doc);
    }
  }

  @override
  Future<DateTime?> syncCursor() async => _cursor;

  @override
  Future<void> keepSyncCursor(DateTime at) async {
    _cursor = at;
  }
}

/// In-memory stub for [ISavedGameRepository].
class InMemorySavedGameRepository implements ISavedGameRepository {
  final Map<ProgressOwner, Map<String, SavedGame>> _saved = {};
  final Map<ProgressOwner, LastPlayed> _lastPlayed = {};

  @override
  Future<void> save(ProgressOwner owner, SavedGame game) async {
    _saved.putIfAbsent(owner, () => {})[game.gameId] = game;
  }

  @override
  Future<bool> hasSaved(ProgressOwner owner, String gameId) async =>
      _saved[owner]?.containsKey(gameId) ?? false;

  @override
  Future<SavedGame> load(ProgressOwner owner, String gameId) async =>
      _saved[owner]?[gameId] ?? (throw StateError('no saved game for $gameId'));

  @override
  Future<void> discard(ProgressOwner owner, String gameId) async {
    _saved[owner]?.remove(gameId);
  }

  @override
  Future<void> rememberLastPlayed(ProgressOwner owner, LastPlayed game) async {
    _lastPlayed[owner] = game;
  }

  @override
  Future<bool> hasLastPlayed(ProgressOwner owner) async =>
      _lastPlayed.containsKey(owner);

  @override
  Future<LastPlayed> lastPlayed(ProgressOwner owner) async =>
      _lastPlayed[owner] ?? (throw StateError('no last played game'));
}

/// In-memory stub for [ISessionStore].
class InMemorySessionStore implements ISessionStore {
  AuthSession? _session;

  @override
  Future<bool> hasSession() async => _session != null;

  @override
  Future<AuthSession> current() async =>
      _session ?? (throw StateError('no stored session'));

  @override
  Future<void> keep(AuthSession session) async {
    _session = session;
  }

  @override
  Future<void> clear() async {
    _session = null;
  }
}

/// Seeds a stored best in a test, whatever was there.
extension SeedProgress on IProgressRepository {
  Future<void> save(ProgressOwner owner, ProgressRecord record) =>
      saveWhen(owner, record, (_) => true);
}
