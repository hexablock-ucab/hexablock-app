import 'package:drift/native.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'disk_asset_reader.dart';
import 'ranked_variants.dart';
import 'seed_progress.dart';

/// Testing API of the drift repositories and the secure session store
/// (AGENTS.md §5).
///
/// Every repository is the real one, over one in-memory database; the
/// levels are the bundled files of the app and the secure storage is an
/// in-memory double. [dispose] closes the database.
class PersistenceTestApi {
  final AppDatabase _database = AppDatabase(NativeDatabase.memory());

  /// The progress repository under test.
  late final DriftProgressRepository progress = DriftProgressRepository(
    _database,
    const ProgressRowMapper(),
  );

  /// The saved-game repository under test.
  late final DriftSavedGameRepository savedGames = DriftSavedGameRepository(
    _database,
  );

  /// The level repository under test, over the bundled level files.
  late final DriftLevelRepository levels = DriftLevelRepository(
    const DiskAssetReader(),
    _database,
    const LevelMapper(),
  );

  /// The session store under test, over an in-memory secure storage.
  late final SecureSessionStore sessions = SecureSessionStore(
    _InMemorySecureStorage(),
  );

  /// The guest.
  final ProgressOwner guest = ProgressOwner.guest();

  /// An account.
  final ProgressOwner alice = ProgressOwner.account('user-alice');

  /// The hour of the first record.
  static final DateTime firstHour = DateTime.utc(2026, 12, 4, 10, 0);

  /// The hour of the second record.
  static final DateTime secondHour = DateTime.utc(2026, 12, 4, 11, 0);

  /// The session the store keeps.
  static final AuthSession session = AuthSession(
    'u-1',
    'player1',
    'token-abc',
    DateTime.utc(2026, 12, 5, 0, 0),
  );

  /// Closes the database.
  Future<void> dispose() => _database.close();

  /// The record of [gameId] at [levelId] with [stats].
  static ProgressRecord record(
    String gameId,
    Map<String, int> stats, {
    String levelId = '',
    DateTime? at,
  }) => (
    gameId: gameId,
    levelId: levelId,
    best: (stats: stats, achievedAt: at ?? firstHour),
  );

  /// [owner] holds [record] as its best, already sent to the API.
  Future<void> givenASyncedBest(
    ProgressOwner owner,
    ProgressRecord record,
  ) async {
    await progress.save(owner, record);
    await progress.clearPending(owner, record.gameId);
  }

  /// Keeps [record] for [owner] under the RANK-1 order of its game.
  Future<void> keep(ProgressOwner owner, ProgressRecord record) async {
    final module = rankedVariants().moduleFor(record.gameId);
    await progress.saveWhen(
      owner,
      record,
      (stored) => module.isBetter(record.best, stored.best),
    );
  }

  /// [owner] holds [record] as its best.
  Future<void> givenABest(ProgressOwner owner, ProgressRecord record) =>
      progress.save(owner, record);

  /// The guest scored 128 and Alice 2048 in Hexa Merge.
  Future<void> givenTheGuestAndAliceHoldMergeScores() async {
    await progress.save(guest, record('hexa-merge', const {'score': 128}));
    await progress.save(alice, record('hexa-merge', const {'score': 2048}));
  }

  /// The best Hexa Merge score of [owner].
  Future<int?> mergeScoreOf(ProgressOwner owner) async =>
      (await progress.bestOf(owner, 'hexa-merge', '')).best.stats['score'];

  /// A Hexa Lines game is saved.
  Future<void> givenASavedLinesGame() => savedGames.save(guest, (
    gameId: 'hexa-lines',
    levelId: '',
    payload: '{"score":42}',
  ));

  /// The bundled header of the first Hexa Fit level.
  Future<LevelHeader> firstFitHeader() async =>
      (await levels.bundled('hexa-fit')).headerOf('hexa-fit-001');

  /// A newer version of the first Hexa Fit level was downloaded; returns its
  /// document.
  Future<String> givenANewerFirstFitLevelDownloaded() async {
    final first = await firstFitHeader();
    final updated = LevelHeader(
      id: first.id,
      gameId: first.gameId,
      number: first.number,
      version: first.version + 1,
      difficulty: first.difficulty,
    );
    final document = (await levels.documentOf(first)).replaceFirst(
      '"version": ${first.version}',
      '"version": ${updated.version}',
    );
    await levels.store([(header: updated, document: document)]);
    return document;
  }

  /// The bundled and downloaded Hexa Fit levels, merged.
  Future<LevelCatalog> mergedFitLevels() async =>
      (await levels.bundled('hexa-fit'))
          .mergedWith(await levels.downloaded('hexa-fit'));

  /// The store keeps [session].
  Future<void> givenAKeptSession() => sessions.keep(session);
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
