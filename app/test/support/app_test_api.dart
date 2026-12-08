import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/l10n/app_strings.dart';
import 'package:hexablock_app/screen_keys.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import 'in_memory_key_value_store.dart';
import 'in_memory_secure_storage.dart';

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
    await _tester.pumpWidget(
      CompositionRoot(
        store: _store,
        secureStorage: _secureStorage,
        database: db,
        httpClient: _httpClient,
        connectivity: _connectivity,
        deviceLanguage: 'es',
      ).buildApp(),
    );
    await _tester.pumpAndSettle();
  }

  /// The player taps the settings button of the home screen.
  Future<void> whenThePlayerOpensTheSettings() =>
      _tap(ScreenKeys.settingsButton);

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
  _StaticConnectivity({required bool online}) : _online = online;
  final bool _online;
  @override
  Future<bool> isOnline() async => _online;
  @override
  void whenOnline(void Function() action) {}
}
