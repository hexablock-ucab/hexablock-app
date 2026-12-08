import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_app/app_info.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/game/game_screen.dart';
import 'package:hexablock_app/l10n/app_strings.dart';
import 'package:hexablock_app/rendering/hex_board_renderer.dart';
import 'package:hexablock_app/screen_keys.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'in_memory_key_value_store.dart';
import 'in_memory_secure_storage.dart';
import 'test_level_asset_reader.dart';

/// Testing API of the app (AGENTS.md §5): the only place in the widget and
/// navigation tests that knows the composition root, the fakes of the ports
/// and how a screen is found. A change in the wiring changes this file only.
class AppTestApi {
  AppTestApi(this._tester);

  final WidgetTester _tester;
  final InMemoryKeyValueStore _store = InMemoryKeyValueStore();
  final InMemorySecureStorage _secureStorage = InMemorySecureStorage();
  IHttpClient _httpClient = _OfflineHttpClient();
  IConnectivity _connectivity = _StaticConnectivity(online: false);
  Preferences? _saved;
  bool _newToTheGames = false;
  Map<String, String> _testLevels = const {};

  /// A Hexa Sort level no player can win: seven cells, six colors and a goal
  /// of 99 removed blocks, so filling the board loses it.
  static const String _unwinnableSortLevel = '''
{
  "formatVersion": 1,
  "gameId": "hexa-sort",
  "levelId": "hexa-sort-001",
  "number": 1,
  "version": 1,
  "difficulty": 1,
  "board": {"topology": "hex", "shape": {"kind": "regular", "radius": 1}},
  "payload": {
    "goal": 99,
    "tray": {
      "seed": 7,
      "colors": ["red", "orange", "yellow", "green", "cyan", "violet"],
      "stackSize": {"min": 1, "max": 1}
    },
    "moveThresholds": [16, 11]
  }
}
''';

  /// Configures a scripted HTTP client and online connectivity for API widget
  /// tests.
  AppTestApi givenBackend(
    Future<HttpResponse> Function(HttpRequest request) handler, {
    bool online = true,
  }) {
    _httpClient = _ScriptedHttpClient(handler);
    _connectivity = _StaticConnectivity(online: online);
    return this;
  }

  KeyValuePreferencesRepository get _preferences =>
      KeyValuePreferencesRepository(_store);

  /// The games the home screen lists, in order.
  static const List<String> games = [
    'hexa-lines',
    'hexa-fit',
    'hexa-sort',
    'hexa-merge',
  ];

  /// A fresh installation: nothing stored, a phone in Spanish.
  AppTestApi givenAFreshInstallation() {
    _saved = null;
    return this;
  }

  /// A player who has never opened any game, so how to play opens by itself
  /// (FR-17). Without it the player has seen how to play of every game (the
  /// first-launch preferences of a phone in Spanish are stored with that
  /// mark), and the other tests start playing at once.
  AppTestApi givenAPlayerNewToTheGames() {
    _newToTheGames = true;
    return this;
  }

  /// Preferences saved earlier in [language] with [theme].
  AppTestApi givenSavedPreferences({
    required Language language,
    ThemeChoice theme = ThemeChoice.dark,
  }) {
    _saved = Preferences(true, true, language, theme, false);
    return this;
  }

  /// A phone of 360 × 780 dp, the smallest the app supports (NFR-07d).
  AppTestApi givenASmallPhone() {
    _tester.view.physicalSize = const Size(360, 780);
    _tester.view.devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    return this;
  }

  /// The only Hexa Sort level is one the player cannot win.
  AppTestApi givenAnUnwinnableSortLevel() {
    _testLevels = const {
      'assets/levels/hexa-sort/hexa-sort-001.json': _unwinnableSortLevel,
    };
    return this;
  }

  /// The app is open on the home screen.
  Future<AppTestApi> givenTheAppIsOpen() async {
    await whenThePlayerStartsTheApp();
    return this;
  }

  /// The app is open on the settings screen.
  Future<AppTestApi> givenTheSettingsAreOpen() async {
    await whenThePlayerStartsTheApp();
    await whenThePlayerOpensTheSettings();
    return this;
  }

  /// The app is open on the first screen of [gameId]: the level select of
  /// a level game, the game itself of an endless game.
  Future<AppTestApi> givenTheGameIsOpen(String gameId) async {
    await whenThePlayerStartsTheApp();
    await whenThePlayerOpensTheGame(gameId);
    return this;
  }

  /// The app is open on the level select of [gameId].
  Future<AppTestApi> givenTheLevelSelectIsOpen(String gameId) =>
      givenTheGameIsOpen(gameId);

  /// The app is open on level [level] of [gameId].
  Future<AppTestApi> givenTheLevelIsOpen(String gameId, int level) async {
    await givenTheLevelSelectIsOpen(gameId);
    await whenThePlayerPicksTheLevel(level);
    return this;
  }

  /// The player won the first Hexa Fit level by playing its solution.
  Future<AppTestApi> givenTheFirstFitLevelIsWon() async {
    await givenTheLevelIsOpen('hexa-fit', 1);
    await whenThePlayerPlaysTheSolutionOf('hexa-fit', 1);
    return this;
  }

  /// The player lost the only Hexa Sort level, which cannot be won.
  Future<AppTestApi> givenTheSortLevelIsLost() async {
    givenAnUnwinnableSortLevel();
    await givenTheLevelIsOpen('hexa-sort', 1);
    await whenThePlayerFillsTheBoard();
    return this;
  }

  /// The player played a piece of Hexa Lines and quit it from the pause
  /// menu, so the game is saved.
  Future<AppTestApi> givenAHexaLinesGameWasQuit() async {
    await givenTheGameIsOpen('hexa-lines');
    await whenThePlayerPicksTrayPiece(0);
    await whenThePlayerTapsTheMiddleOfTheBoard();
    await whenThePlayerPausesAndQuits();
    return this;
  }

  /// The player swiped Hexa Merge and quit it from the pause menu, so the
  /// game is saved.
  Future<AppTestApi> givenAHexaMergeGameWasQuit() async {
    await givenTheGameIsOpen('hexa-merge');
    await whenThePlayerSwipesTheBoard();
    await whenThePlayerPausesAndQuits();
    return this;
  }

  /// The player opens the app.
  Future<void> whenThePlayerStartsTheApp() async {
    rootBundle.clear();
    final saved = _newToTheGames
        ? _saved
        : games.fold(
            _saved ?? Preferences.firstLaunch('es'),
            (preferences, game) => preferences.withHowToSeen(game),
          );
    if (saved != null) {
      await _preferences.save(saved);
    }
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final app = await _tester.runAsync(
      () => CompositionRoot(
        store: _store,
        secureStorage: _secureStorage,
        database: db,
        httpClient: _httpClient,
        connectivity: _connectivity,
        assets: _testLevels.isEmpty ? null : TestLevelAssetReader(_testLevels),
        deviceLanguage: 'es',
      ).buildApp(),
    );
    await _tester.pumpWidget(app!);
    await _tester.pumpAndSettle();
  }

  /// The player taps the settings button of the home screen.
  Future<void> whenThePlayerOpensTheSettings() =>
      _tap(ScreenKeys.settingsButton);

  /// The player opens the credits from the settings, scrolling down to
  /// their row, the last of the list.
  Future<void> whenThePlayerOpensTheCredits() async {
    await _tap(ScreenKeys.settingsButton);
    await _scrollTo(ScreenKeys.settings, ScreenKeys.creditsRow);
    await _tap(ScreenKeys.creditsRow);
  }

  /// The player scrolls down the credits and taps the open-source licenses.
  Future<void> whenThePlayerOpensTheLicenses() async {
    await _scrollTo(ScreenKeys.credits, ScreenKeys.openSourceLicenses);
    await _tap(ScreenKeys.openSourceLicenses);
  }

  /// Scrolls the list of the screen [screen] until [target] is built; a
  /// lazy list does not build the rows below the fold.
  Future<void> _scrollTo(Key screen, Key target) => _tester.scrollUntilVisible(
    find.byKey(target),
    200,
    scrollable: find
        .descendant(of: find.byKey(screen), matching: find.byType(Scrollable))
        .first,
  );

  /// The player taps the card of [gameId].
  Future<void> whenThePlayerOpensTheGame(String gameId) =>
      _tap(ScreenKeys.gameCard(gameId));

  /// The player picks the language of [languageCode].
  Future<void> whenThePlayerPicksTheLanguage(String languageCode) =>
      _tap(ScreenKeys.language(languageCode));

  /// The player picks the light theme.
  Future<void> whenThePlayerPicksTheLightTheme() =>
      _tap(ScreenKeys.theme(ThemeChoice.light.name));

  /// The player picks level [level] on the level select.
  Future<void> whenThePlayerPicksTheLevel(int level) =>
      _tap(ScreenKeys.level(level));

  /// The player taps the Continue card on the home screen.
  Future<void> whenThePlayerContinuesTheLastGame() =>
      _tap(ScreenKeys.continueCard);

  /// The player pauses the game.
  Future<void> whenThePlayerPauses() => _tap(ScreenKeys.pauseButton);

  /// The player pauses and restarts the game.
  Future<void> whenThePlayerPausesAndRestarts() async {
    await _tap(ScreenKeys.pauseButton);
    await _tap(ScreenKeys.pauseRestart);
  }

  /// The player pauses and quits the level.
  Future<void> whenThePlayerPausesAndQuits() async {
    await _tap(ScreenKeys.pauseButton);
    await _tap(ScreenKeys.pauseQuit);
  }

  /// The player picks tray piece [slot].
  Future<void> whenThePlayerPicksTrayPiece(int slot) =>
      _tap(ScreenKeys.traySlot(slot));

  /// The player taps the undo button.
  Future<void> whenThePlayerTapsUndo() => _tap(ScreenKeys.undoButton);

  /// The player taps the redo button.
  Future<void> whenThePlayerTapsRedo() => _tap(ScreenKeys.redoButton);

  /// The player swipes the board until a slide takes effect.
  Future<void> whenThePlayerSwipesTheBoard() async {
    const swipes = [
      Offset(120, 0),
      Offset(-120, 0),
      Offset(60, 104),
      Offset(-60, -104),
    ];
    for (final delta in swipes) {
      await _tester.drag(find.byKey(ScreenKeys.board), delta);
      await _tester.pumpAndSettle();
      if (_isButtonEnabled(ScreenKeys.undoButton)) {
        return;
      }
    }
  }

  /// The player taps the how-to-play button of the screen on top.
  Future<void> whenThePlayerOpensHowToPlay() =>
      _tap(ScreenKeys.howToPlayButton);

  /// The player pauses and picks How to play.
  Future<void> whenThePlayerPausesAndOpensHowToPlay() async {
    await _tap(ScreenKeys.pauseButton);
    await _tap(ScreenKeys.pauseHowToPlay);
  }

  /// The player closes how to play.
  Future<void> whenThePlayerClosesHowToPlay() =>
      _tap(ScreenKeys.howToPlayGotIt);

  /// The player taps the middle of the board.
  Future<void> whenThePlayerTapsTheMiddleOfTheBoard() => _tap(ScreenKeys.board);

  /// The player plays the solution written in level [level] of [gameId]:
  /// for each piece, picks it, turns it and drops it where the file says.
  Future<void> whenThePlayerPlaysTheSolutionOf(String gameId, int level) async {
    final number = level.toString().padLeft(3, '0');
    final text = await _tester.runAsync(
      () => rootBundle.loadString('assets/levels/$gameId/$gameId-$number.json'),
    );
    final payload =
        (jsonDecode(text!) as Map<String, Object?>)['payload']!
            as Map<String, Object?>;
    final solution = (payload['solution']! as List<Object?>)
        .cast<Map<String, Object?>>();
    for (final (piece, placement) in solution.indexed) {
      // The last piece of the tray is picked by itself, so a tap would turn it.
      if (_gameView.tray.length > 1) {
        await _tap(ScreenKeys.traySlot(piece));
      }
      for (var turn = 0; turn < (placement['rotation']! as int); turn++) {
        await _tap(ScreenKeys.traySlot(piece));
      }
      await _tapCell(
        _cellThatDropsAt(
          piece,
          (placement['at']! as List<Object?>).cast<int>(),
        ),
      );
    }
  }

  /// The cell to tap so that the tray piece in [slot] lands with its origin
  /// on [at]: a drop puts the middle of the piece on the tapped cell.
  List<int> _cellThatDropsAt(int slot, List<int> at) {
    final shape = [
      for (final cell in _gameView.tray.firstWhere((p) => p.slot == slot).cells)
        Coordinate(cell),
    ];
    final origin = Coordinate(at);
    final topology = HexTopology();
    return [
      for (final cell in shape)
        [at[0] + cell.component(0), at[1] + cell.component(1)],
    ].firstWhere((tap) => dropAnchor(topology, shape, tap) == origin);
  }

  /// The player taps empty cells until the game ends.
  Future<void> whenThePlayerFillsTheBoard() async {
    for (var tap = 0; tap < 200; tap++) {
      final view = _gameView;
      if (view.phase != PhaseKind.playing) {
        return;
      }
      final empty = view.board.cells.firstWhere((c) => c.fills.isEmpty);
      await _tapCell(empty.position);
    }
  }

  /// The player taps the next-level action of the result panel.
  Future<void> whenThePlayerPlaysTheNextLevel() => _tap(ScreenKeys.nextLevel);

  /// The player taps the retry action of the result panel.
  Future<void> whenThePlayerRetries() => _tap(ScreenKeys.retryLevel);

  /// The player goes back.
  Future<void> whenThePlayerGoesBack() async {
    await _tester.pageBack();
    await _tester.pumpAndSettle();
  }

  Future<void> _tap(Key key) async {
    for (var i = 0; i < 10 && find.byKey(key).evaluate().isEmpty; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await _tester.pumpAndSettle();
    }
    await _tester.ensureVisible(find.byKey(key));
    await _tester.pumpAndSettle();
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }

  /// The view the game screen on top draws.
  SessionView get _gameView =>
      _tester.widget<GameScreen>(find.byType(GameScreen)).viewModel.view!;

  /// Taps the centre of [cell], placed as the game screen fits the board to
  /// the space it gets (the board is centred and scaled to 95 %).
  Future<void> _tapCell(List<int> cell) async {
    final board = _gameView.board;
    final unit = HexBoardRenderer(1, Offset.zero);
    final centres = [for (final c in board.cells) unit.centreOf(c.position)];
    final minX = centres.map((c) => c.dx).reduce(math.min);
    final maxX = centres.map((c) => c.dx).reduce(math.max);
    final minY = centres.map((c) => c.dy).reduce(math.min);
    final maxY = centres.map((c) => c.dy).reduce(math.max);
    final area = _tester.getRect(find.byKey(ScreenKeys.board));
    final size =
        math.min(
          area.width / (maxX - minX + math.sqrt(3)),
          area.height / (maxY - minY + 2.4),
        ) *
        0.95;
    final origin = Offset(
      area.width / 2 - (minX + maxX) / 2 * size,
      area.height / 2 - (minY + maxY) / 2 * size,
    );
    await _tester.tapAt(
      area.topLeft + HexBoardRenderer(size, origin).centreOf(cell),
    );
    await _tester.pumpAndSettle();
  }

  /// The statistic [labelKey] of the game screen shows [value].
  void thenTheStatShows(String labelKey, String value) {
    final label = const AppStrings(Language.es).text(labelKey).toUpperCase();
    final column = find.ancestor(
      of: find.text(label),
      matching: find.byType(Column),
    );
    expect(
      find.descendant(of: column.first, matching: find.text(value)),
      findsOneWidget,
    );
  }

  /// The statistic [labelKey] of the game screen does not show [value].
  void thenTheStatIsNot(String labelKey, String value) {
    final label = const AppStrings(Language.es).text(labelKey).toUpperCase();
    final column = find.ancestor(
      of: find.text(label),
      matching: find.byType(Column),
    );
    expect(
      find.descendant(of: column.first, matching: find.text(value)),
      findsNothing,
    );
  }

  /// The undo button is enabled.
  void thenUndoIsEnabled() {
    expect(_isButtonEnabled(ScreenKeys.undoButton), isTrue);
  }

  /// The undo button is disabled or absent.
  void thenUndoIsDisabled() {
    expect(_isButtonEnabled(ScreenKeys.undoButton), isFalse);
  }

  /// The redo button is enabled.
  void thenRedoIsEnabled() {
    expect(_isButtonEnabled(ScreenKeys.redoButton), isTrue);
  }

  /// The redo button is disabled or absent.
  void thenRedoIsDisabled() {
    expect(_isButtonEnabled(ScreenKeys.redoButton), isFalse);
  }

  /// The board-hidden placeholder is shown while paused (FIT-6).
  void thenTheBoardIsHidden() {
    expect(find.byKey(ScreenKeys.boardHidden), findsOneWidget);
  }

  /// Tray piece [slot] is shown in the tray.
  void thenTrayPieceIsShown(int slot) {
    expect(find.byKey(ScreenKeys.traySlot(slot)), findsOneWidget);
  }

  /// Tray piece [slot] is no longer in the tray.
  void thenTrayPieceIsGone(int slot) {
    expect(find.byKey(ScreenKeys.traySlot(slot)), findsNothing);
  }

  /// The Continue card is shown on the home screen.
  void thenContinueCardIsShown() {
    expect(find.byKey(ScreenKeys.continueCard), findsOneWidget);
  }

  bool _isButtonEnabled(Key key) {
    final finder = find.byKey(key);
    if (finder.evaluate().isEmpty) {
      return false;
    }
    return _tester.widget<IconButton>(finder).onPressed != null;
  }

  /// The home screen is on top.
  void thenTheHomeScreenIsShown() {
    expect(find.byKey(ScreenKeys.home), findsOneWidget);
  }

  /// The settings screen is on top.
  void thenTheSettingsScreenIsShown() {
    expect(find.byKey(ScreenKeys.settings), findsOneWidget);
  }

  /// The credits show the team and, at their foot, the version of the app
  /// in [language].
  Future<void> thenTheCreditsShowTheTeamAndTheVersion(Language language) async {
    expect(find.byKey(ScreenKeys.credits), findsOneWidget);
    expect(find.text('Valentina Maza'), findsOneWidget);
    await _scrollTo(ScreenKeys.credits, ScreenKeys.appVersion);
    final version = _tester.widget<Text>(find.byKey(ScreenKeys.appVersion));
    expect(
      version.data,
      AppStrings(language).text('versionLabel', {'version': appVersion}),
    );
  }

  /// Flutter's page of open-source licenses is on top.
  void thenTheLicensesAreShown() {
    expect(find.byType(LicensePage), findsOneWidget);
  }

  /// The level select of a level game is on top.
  void thenTheLevelSelectIsShown() {
    expect(find.byKey(ScreenKeys.levelSelect), findsOneWidget);
  }

  /// How to play is open, with the paused-clock chip only when [clock].
  void thenHowToPlayIsShown({required bool clock}) {
    expect(find.byKey(ScreenKeys.howToPlay), findsOneWidget);
    expect(
      find.byKey(ScreenKeys.howToPlayClock),
      clock ? findsOneWidget : findsNothing,
    );
  }

  /// How to play is closed.
  void thenHowToPlayIsClosed() {
    expect(find.byKey(ScreenKeys.howToPlay), findsNothing);
  }

  /// The pause menu is open.
  void thenThePauseMenuIsShown() {
    expect(find.byKey(ScreenKeys.pauseMenu), findsOneWidget);
  }

  /// The victory panel is shown, with the action that opens the next level.
  void thenTheVictoryPanelIsShown() {
    expect(find.byKey(ScreenKeys.resultPanel), findsOneWidget);
    expect(find.byKey(ScreenKeys.nextLevel), findsOneWidget);
  }

  /// The defeat panel is shown: it offers to retry and no next level.
  void thenTheDefeatPanelIsShown() {
    expect(find.byKey(ScreenKeys.resultPanel), findsOneWidget);
    expect(find.byKey(ScreenKeys.retryLevel), findsOneWidget);
    expect(find.byKey(ScreenKeys.nextLevel), findsNothing);
  }

  /// No result panel is shown: the level is being played.
  void thenTheLevelIsBeingPlayed() {
    expect(find.byKey(ScreenKeys.resultPanel), findsNothing);
    expect(_gameView.phase, PhaseKind.playing);
  }

  /// The game screen plays level [level]: its title names it.
  void thenTheLevelIsOpen(int level) {
    final bar = _tester.widget<AppBar>(
      find.descendant(
        of: find.byKey(ScreenKeys.gameEntry),
        matching: find.byType(AppBar),
      ),
    );
    final levelName = const AppStrings(Language.es)
        .text('levelNumber', {'level': level});
    expect((bar.title! as Text).data, endsWith(levelName));
  }

  /// No game screen is on top.
  void thenNoGameScreenIsShown() {
    expect(find.byKey(ScreenKeys.gameEntry), findsNothing);
  }

  /// The screen of a game is on top.
  void thenTheGameScreenIsShown() {
    expect(find.byKey(ScreenKeys.gameEntry), findsOneWidget);
  }

  /// One card per game, in [games] order.
  void thenEveryGameHasACard() {
    final tops = [
      for (final id in games)
        _tester.getTopLeft(find.byKey(ScreenKeys.gameCard(id))).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
  }

  /// The settings title is in [language], and [language] is stored.
  Future<void> thenTheSettingsAreIn(Language language) async {
    final title = _tester.widget<Text>(find.byKey(ScreenKeys.settingsTitle));
    expect(title.data, AppStrings(language).text('settingsTitle'));
    expect((await _preferences.load()).language, language);
  }

  /// The light theme is stored.
  Future<void> thenTheLightThemeIsStored() async {
    expect((await _preferences.load()).theme, ThemeChoice.light);
  }

  /// A first launch stored the theme as the system.
  Future<void> thenTheSystemThemeIsStored() async {
    expect((await _preferences.load()).theme, ThemeChoice.system);
  }

  /// Nothing overflowed while drawing (NFR-07d, NFR-07e).
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
  }

  /// The settings button is at least 48 × 48 dp (NFR-07b).
  void thenTheSettingsButtonIsLargeEnough() {
    final size = _tester.getSize(find.byKey(ScreenKeys.settingsButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  }

  /// Opens the account screen from the home sync chip.
  Future<void> whenThePlayerOpensTheAccount() => _tap(ScreenKeys.homeSyncChip);

  /// Opens the leaderboard screen from the home screen.
  Future<void> whenThePlayerOpensTheLeaderboard() =>
      _tap(ScreenKeys.leaderboardButton);

  /// Switches the account screen to create-account mode.
  Future<void> whenThePlayerPicksCreateAccount() =>
      _tap(ScreenKeys.accountCreateTab);

  /// Submits the account form.
  Future<void> whenThePlayerSubmitsTheAccountForm() =>
      _tap(ScreenKeys.accountSubmitButton);

  /// Enters [text] into the field with [key].
  Future<void> whenThePlayerEnters(Key key, String text) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.enterText(find.byKey(key), text);
    await _tester.pumpAndSettle();
  }

  /// Switches leaderboard variant tab to [gameId].
  Future<void> whenThePlayerPicksLeaderboardGame(String gameId) =>
      _tap(ScreenKeys.leaderboardGameTab(gameId));

  /// The account screen is shown.
  void thenTheAccountScreenIsShown() {
    expect(find.byKey(ScreenKeys.account), findsOneWidget);
  }

  /// The leaderboard screen is shown.
  void thenTheLeaderboardScreenIsShown() {
    expect(find.byKey(ScreenKeys.leaderboard), findsOneWidget);
  }
}

class _OfflineHttpClient implements IHttpClient {
  @override
  Future<HttpResponse> send(HttpRequest request) async =>
      throw const HttpTransportException(
        HttpTransportFailure.offline,
        'Offline test stub',
      );
}

class _ScriptedHttpClient implements IHttpClient {
  _ScriptedHttpClient(this._handler);
  final Future<HttpResponse> Function(HttpRequest request) _handler;
  @override
  Future<HttpResponse> send(HttpRequest request) => _handler(request);
}

class _StaticConnectivity implements IConnectivity {
  _StaticConnectivity({required this._online});
  final bool _online;
  @override
  Future<bool> isOnline() async => _online;
  @override
  void whenOnline(void Function() action) {}
}
