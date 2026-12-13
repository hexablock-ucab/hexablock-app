import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_app/app_info.dart';
import 'package:hexablock_app/common/onix/onix_buttons.dart';
import 'package:hexablock_app/common/onix/onix_toast.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/game/dragged_piece.dart';
import 'package:hexablock_app/game/game_screen.dart';
import 'package:hexablock_app/game/game_stage.dart';
import 'package:hexablock_app/game/stage_effects.dart';
import 'package:hexablock_app/game/stage_painter.dart';
import 'package:hexablock_app/l10n/app_strings.dart';
import 'package:hexablock_app/screen_keys.dart';
import 'package:hexablock_app/theme/hexablock_theme.dart';
import 'package:hexablock_app/theme/onix_motion.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'fixed_clock.dart';
import 'in_memory_key_value_store.dart';
import 'in_memory_secure_storage.dart';
import 'recording_game_audio.dart';
import 'slow_storage.dart';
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
  final SlowStorage _storage = SlowStorage();
  Preferences? _saved;
  bool _newToTheGames = false;
  Map<String, String> _testLevels = const {};
  AppDatabase? _database;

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

  /// A Hexa Sort level won with [goal] blocks; with its seed, the first two
  /// stacks have five red tiles each.
  static String _sortLevelOfTwoStacks(int goal) =>
      '''
{
  "formatVersion": 1,
  "gameId": "hexa-sort",
  "levelId": "hexa-sort-001",
  "number": 1,
  "version": 1,
  "difficulty": 1,
  "board": {"topology": "hex", "shape": {"kind": "regular", "radius": 1}},
  "payload": {
    "goal": $goal,
    "tray": {
      "seed": 342,
      "colors": ["red", "cyan"],
      "stackSize": {"min": 5, "max": 5}
    },
    "moveThresholds": [4, 2]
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

  /// The API knows every account it is asked for: the user id of an account
  /// is its email, and it holds no progress nor new levels.
  AppTestApi givenABackendWithAccounts() => givenBackend((request) async {
    final path = request.uri.path;
    final sent = request.body == null
        ? const <String, Object?>{}
        : jsonDecode(request.body!) as Map<String, Object?>;
    final Object data;
    if (path.endsWith('/auth/login')) {
      final email = sent['email']! as String;
      data = {
        'user': {
          'userId': email,
          'email': email,
          'username': email.split('@').first,
          'role': 'PLAYER',
        },
        'accessToken': 'token-$email',
        'tokenType': 'Bearer',
        'expiresIn': 604800,
      };
    } else if (path.endsWith('/levels')) {
      data = {
        'syncedAt': '2026-12-08T12:00:00.000Z',
        'levels': const <Object>[],
      };
    } else {
      final gameId = sent['gameId']! as String;
      final hasLevels = gameId == 'hexa-fit' || gameId == 'hexa-sort';
      data = hasLevels
          ? {
              'gameId': gameId,
              'progressMode': 'LEVELS',
              'levels': const <Object>[],
            }
          : {
              'gameId': gameId,
              'progressMode': 'ENDLESS',
              'stats': null,
              'achievedAt': null,
            };
    }
    return (
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode({
        'success': true,
        'data': data,
        'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
      }),
    );
  });

  bool _serverReachable = true;

  /// The server holds the first [levels] levels of [gameId] as completed by
  /// the account; while it is not [reachable], asking for them fails.
  AppTestApi givenAnAccountThatCompleted(
    String gameId, {
    required int levels,
    bool reachable = true,
  }) {
    _serverReachable = reachable;
    return givenBackend((request) async {
      final Map<String, Object?> data;
      if (request.uri.path.endsWith('/levels')) {
        data = {
          'syncedAt': '2026-12-08T12:00:00.000Z',
          'levels': const <Object>[],
        };
      } else {
        if (!_serverReachable) {
          throw const HttpTransportException(
            HttpTransportFailure.timeout,
            'The server is still waking up',
          );
        }
        final asked =
            (jsonDecode(request.body!) as Map<String, Object?>)['gameId']!
                as String;
        data = asked == 'hexa-fit' || asked == 'hexa-sort'
            ? {
                'gameId': asked,
                'progressMode': 'LEVELS',
                'levels': [
                  if (asked == gameId)
                    for (var i = 1; i <= levels; i++)
                      {
                        'levelId': '$asked-${'$i'.padLeft(3, '0')}',
                        'stats': {'moves': 10, 'stars': 3, 'score': 100},
                        'achievedAt': '2026-12-01T12:00:00.000Z',
                      },
                ],
              }
            : {
                'gameId': asked,
                'progressMode': 'ENDLESS',
                'stats': null,
                'achievedAt': null,
              };
      }
      return (
        statusCode: 200,
        headers: const <String, String>{},
        body: jsonEncode({
          'success': true,
          'data': data,
          'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
        }),
      );
    });
  }

  /// The device still holds a signed-in session.
  AppTestApi givenAKeptSession() {
    _secureStorage.write(
      'auth.session',
      jsonEncode({
        'userId': 'ana',
        'username': 'ana',
        'accessToken': 'token',
        'expiresAt': '2027-01-01T00:00:00.000Z',
      }),
    );
    return this;
  }

  /// The network stops answering while the app stays open.
  void givenTheNetworkDrops() => _rankingDown = true;

  /// The network answers again and the device notices it.
  Future<void> whenTheNetworkReturns() async {
    _rankingDown = false;
    (_connectivity as _StaticConnectivity).returns();
    await _tester.pumpAndSettle();
  }

  /// The ranking says it is the one loaded before, or not.
  void thenTheRankingSaysItIsOld({required bool old}) => expect(
    find.byKey(ScreenKeys.leaderboardStaleNote),
    old ? findsOneWidget : findsNothing,
  );

  /// The ranking offers to sign in, or not.
  void thenTheRankingInvitesToSignIn({required bool invited}) => expect(
    find.byKey(ScreenKeys.leaderboardSignInNote),
    invited ? findsOneWidget : findsNothing,
  );

  Future<void> whenThePlayerAnswersTheInvitation() async {
    await _tester.tap(find.byKey(ScreenKeys.leaderboardSignInButton));
    await _tester.pumpAndSettle();
  }

  bool _rankingDown = false;

  /// The server answers again and the device notices its connection.
  Future<void> whenTheConnectionReturns() async {
    _serverReachable = true;
    (_connectivity as _StaticConnectivity).returns();
    await _tester.pumpAndSettle();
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
    Language language = Language.es,
    ThemeChoice theme = ThemeChoice.dark,
    bool hapticsOn = true,
  }) {
    _saved = Preferences(
      true,
      true,
      language,
      theme,
      false,
      const {},
      hapticsOn,
    );
    return this;
  }

  /// The phone shows everything with [brightness].
  AppTestApi givenAPhoneIn(Brightness brightness) {
    _tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(_tester.platformDispatcher.clearPlatformBrightnessTestValue);
    return this;
  }

  /// The loading screen is painted with the background of the [theme].
  void thenTheLoadingScreenUses(Brightness theme) {
    final splash = _tester.widget<Material>(find.byKey(ScreenKeys.splash));
    expect(
      splash.color,
      DesignColors(theme == Brightness.dark ? 'dark' : 'light').color('bg'),
    );
  }

  /// The player asked the phone for less motion.
  AppTestApi givenReducedMotion() {
    _tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(_tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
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

  /// A Hexa Sort level whose two first stacks complete a block; it is won
  /// with [goal] of them.
  AppTestApi givenASortLevelOfTwoStacks({int goal = 1}) {
    _testLevels = {
      'assets/levels/hexa-sort/hexa-sort-001.json': _sortLevelOfTwoStacks(goal),
    };
    return this;
  }

  /// The storage of the phone answers late from now on.
  void givenASlowStorage() => _storage.isSlow = true;

  /// A phone of [width] × [height] dp at density 1.
  AppTestApi givenAPhoneOf(double width, double height) {
    _tester.view.physicalSize = Size(width, height);
    _tester.view.devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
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
    await whenThePlayerPlaysTheLevel(level);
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
    await givenAHexaLinesGameWasPlayed();
    await whenThePlayerPausesAndQuits();
    return this;
  }

  /// The player is in a game of Hexa Lines and has played one piece.
  Future<AppTestApi> givenAHexaLinesGameWasPlayed() async {
    await givenTheGameIsOpen('hexa-lines');
    await whenThePlayerPicksTrayPiece(0);
    await whenThePlayerTapsTheMiddleOfTheBoard();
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

  bool _withLoadingScreen = false;

  /// The app opens on its loading screen, as on a device.
  AppTestApi givenTheLoadingScreen() {
    _withLoadingScreen = true;
    return this;
  }

  /// The player opens the app.
  Future<void> whenThePlayerStartsTheApp() async {
    await whenThePlayerStartsTheAppWithoutWaiting();
    await _tester.pumpAndSettle();
  }

  /// The player opens the app and sees its first frame.
  Future<void> whenThePlayerStartsTheAppWithoutWaiting() async {
    _listenToTheHaptics();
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
    final db = AppDatabase(NativeDatabase.memory().interceptWith(_storage));
    _database = db;
    addTearDown(db.close);
    final app = await _tester.runAsync(
      () => CompositionRoot(
        store: _store,
        secureStorage: _secureStorage,
        database: db,
        httpClient: _httpClient,
        connectivity: _connectivity,
        assets: _testLevels.isEmpty ? null : TestLevelAssetReader(_testLevels),
        clock: FixedClock(DateTime.utc(2026, 12, 8, 12)),
        deviceLanguage: 'es',
        audio: _audio,
        showsSplash: _withLoadingScreen,
      ).buildApp(),
    );
    await _tester.pumpWidget(app!);
  }

  /// The player taps the settings button of the home screen.
  Future<void> whenThePlayerOpensTheSettings() =>
      _tap(ScreenKeys.settingsButton);

  /// The player taps the settings button and [after] passes.
  Future<void> whenThePlayerOpensTheSettingsAnd(Duration after) async {
    await _tester.tap(find.byKey(ScreenKeys.settingsButton));
    await _tester.pump();
    await _pumpFor(after);
  }

  /// The settings are not opaque yet and, when [growing], smaller than the
  /// screen (spec §8, `ui.pantalla`).
  void thenTheSettingsAreComingIn({required bool growing}) {
    final screen = find.byKey(ScreenKeys.settings);
    final fades = _tester.widgetList<FadeTransition>(
      find.ancestor(of: screen, matching: find.byType(FadeTransition)),
    );
    expect(fades.map((f) => f.opacity.value), contains(inExclusiveRange(0, 1)));
    expect(
      _tester.getRect(screen).width,
      growing ? lessThan(_screenWidth) : _screenWidth,
    );
  }

  /// The settings cover the whole screen.
  void thenTheSettingsFillTheScreen() =>
      expect(_tester.getRect(find.byKey(ScreenKeys.settings)).left, 0);

  double get _screenWidth =>
      _tester.view.physicalSize.width / _tester.view.devicePixelRatio;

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

  /// The player taps the card of [gameId], swiping the carousel to it.
  Future<void> whenThePlayerOpensTheGame(String gameId) async {
    await whenThePlayerTapsTheCardOf(gameId);
    // A game without levels asks to play first, unless one is saved.
    if (find.byKey(ScreenKeys.entryPlay).evaluate().isNotEmpty) {
      await whenThePlayerTapsPlayOnTheEntry();
    }
  }

  /// The player taps the card of [gameId] on the home screen.
  Future<void> whenThePlayerTapsTheCardOf(String gameId) async {
    await _showCard(gameId);
    await _tap(ScreenKeys.gameCard(gameId));
  }

  /// The player taps Play on the entry of a game.
  Future<void> whenThePlayerTapsPlayOnTheEntry() => _tap(ScreenKeys.entryPlay);

  /// The entry of a game is on top.
  void thenTheGameEntryIsShown() =>
      expect(find.byKey(ScreenKeys.gameEntry), findsOneWidget);

  /// The entry offers to play and to read how to play.
  void thenPlayAndHowToPlayAreOffered() {
    expect(find.byKey(ScreenKeys.entryPlay), findsOneWidget);
    expect(find.byKey(ScreenKeys.howToPlayButton), findsOneWidget);
  }

  /// The player taps Play on the card of [gameId].
  Future<void> whenThePlayerPlays(String gameId) async {
    await _showCard(gameId);
    await _tap(ScreenKeys.gamePlay(gameId));
  }

  /// The player starts playing [gameId] from its card: the first level of
  /// a level game, a free game of an endless one.
  Future<void> whenThePlayerPlaysTheFirstLevelOf(String gameId) async {
    await whenThePlayerOpensTheGame(gameId);
    if (find.byKey(ScreenKeys.level(1)).evaluate().isNotEmpty) {
      await whenThePlayerPlaysTheLevel(1);
    }
  }

  /// The player taps the back-to-home arrow of the game bar.
  Future<void> whenThePlayerTapsBackToHome() => _tap(ScreenKeys.backHome);

  /// The player swipes the home carousel one card to the left.
  Future<void> whenThePlayerSwipesTheCarousel() => _swipeCarousel(-200);

  Future<void> _swipeCarousel(double dx) async {
    await _tester.fling(
      find.byKey(ScreenKeys.homeCarousel),
      Offset(dx, 0),
      800,
    );
    await _tester.pumpAndSettle();
  }

  // Swipes the home carousel until the card of [gameId] is fully on
  // screen: the carousel builds only the cards near the one in view. It
  // starts from the first card, so it finds cards on either side.
  Future<void> _showCard(String gameId) async {
    if (_isCardShown(gameId)) {
      return;
    }
    for (var i = 0; i < games.length; i++) {
      await _swipeCarousel(200);
    }
    for (var i = 0; i < games.length && !_isCardShown(gameId); i++) {
      await whenThePlayerSwipesTheCarousel();
    }
  }

  bool _isCardShown(String gameId) {
    final card = find.byKey(ScreenKeys.gameCard(gameId));
    if (card.evaluate().isEmpty) {
      return false;
    }
    final rect = _tester.getRect(card);
    final screen = _tester.getRect(find.byKey(ScreenKeys.homeCarousel));
    return rect.left >= screen.left && rect.right <= screen.right;
  }

  /// The card of [gameId] rests in the middle of the carousel.
  void thenTheCardIsCentred(String gameId) => expect(
    _tester.getCenter(find.byKey(ScreenKeys.gameCard(gameId))).dx,
    moreOrLessEquals(
      _tester.getCenter(find.byKey(ScreenKeys.homeCarousel)).dx,
      epsilon: 1,
    ),
  );

  /// The status bar was left readable over the [theme] by what came before.
  AppTestApi givenTheStatusBarReadableOver(Brightness theme) {
    SystemChrome.setSystemUIOverlayStyle(
      theme == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );
    return this;
  }

  /// The status bar draws its icons to be read over the [theme].
  void thenTheStatusBarIsReadableOver(Brightness theme) {
    final style = SystemChrome.latestStyle!;
    final icons = theme == Brightness.dark ? Brightness.light : Brightness.dark;
    // Android takes the brightness of the icons; iOS, the one of the bar.
    expect(style.statusBarIconBrightness, icons);
    expect(style.statusBarBrightness, theme);
  }

  /// The player picks the language of [languageCode].
  Future<void> whenThePlayerPicksTheLanguage(String languageCode) =>
      _tap(ScreenKeys.language(languageCode));

  /// The player picks the light theme.
  Future<void> whenThePlayerPicksTheLightTheme() async {
    final target = ScreenKeys.theme(ThemeChoice.light.name);
    await _scrollTo(ScreenKeys.settings, target);
    await _tap(target);
  }

  /// The player picks level [level] on the level select.
  Future<void> whenThePlayerPicksTheLevel(int level) =>
      _tap(ScreenKeys.level(level));

  /// The player selects level [level] and starts it, with the button unless
  /// the level was already selected and the tap started it.
  Future<void> whenThePlayerPlaysTheLevel(int level) async {
    await whenThePlayerPicksTheLevel(level);
    if (find.byKey(ScreenKeys.levelPlay).evaluate().isNotEmpty) {
      await whenThePlayerTapsPlayOnTheLevels();
    }
  }

  /// The player taps the Play button under the levels.
  Future<void> whenThePlayerTapsPlayOnTheLevels() => _tap(ScreenKeys.levelPlay);

  /// The sheet under the levels is about level [level].
  void thenTheSelectedLevelIs(int level) => expect(
    find.descendant(
      of: find.byKey(ScreenKeys.levelDock),
      matching: find.text(
        AppStrings.of(_tester.element(find.byKey(ScreenKeys.levelDock)))
            .text('levelNumber', {'level': level}),
      ),
    ),
    findsOneWidget,
  );

  /// The sheet says level [level] opens after completing level [after].
  void thenTheLevelIsAnnouncedLocked(int level, {required int after}) => expect(
    find.text(
      AppStrings.of(_tester.element(find.byKey(ScreenKeys.levelDock)))
          .text('levelLocked', {'level': level, 'required': after}),
    ),
    findsOneWidget,
  );

  /// The sheet offers to continue the saved level or to start it again.
  void thenContinueAndNewGameAreOffered() {
    expect(find.byKey(ScreenKeys.resumeContinue), findsOneWidget);
    expect(find.byKey(ScreenKeys.resumeNewGame), findsOneWidget);
  }

  /// The player taps the Continue card on the home screen.
  Future<void> whenThePlayerContinuesTheLastGame() =>
      _tap(ScreenKeys.continueCard);

  /// The player does nothing for [time].
  Future<void> whenThePlayerWaits(Duration time) async {
    const frame = Duration(milliseconds: 100);
    for (var waited = Duration.zero; waited < time; waited += frame) {
      await _tester.pump(frame);
    }
  }

  /// [seconds] pass on the clock of the phone, which a test cannot fake: the
  /// figure of the time counts with a [Stopwatch].
  Future<void> whenSecondsPass(double seconds) async {
    await _tester.runAsync(
      () => Future<void>.delayed(
        Duration(milliseconds: (seconds * 1000).round()),
      ),
    );
    await _tester.pump(const Duration(seconds: 1));
  }

  /// The score the HUD shows.
  String get scoreOfTheGame => _statValue('hudScore');

  /// The HUD shows the time [text].
  void thenTheClockShows(String text) => expect(_statValue('hudTime'), text);

  /// The player touches the board, without a move.
  Future<void> whenThePlayerTouchesTheBoard() async {
    await _tester.tapAt(_tester.getCenter(find.byKey(ScreenKeys.board)));
    await _tester.pump();
  }

  /// A hand shows a first move (FR-70).
  void thenTheHintIsShown() =>
      expect(find.byKey(ScreenKeys.hint), findsOneWidget);

  /// No hand shows a move.
  void thenTheHintIsGone() => expect(find.byKey(ScreenKeys.hint), findsNothing);

  /// The player pauses the game.
  Future<void> whenThePlayerPauses() => _tap(ScreenKeys.pauseButton);

  /// The player places the first tray stack on an empty cell.
  Future<void> whenThePlayerFillsTheFirstCell() async {
    await whenThePlayerPicksTrayPiece(0);
    await whenThePlayerTapsTheMiddleOfTheBoard();
  }

  /// The player leaves the game with the back arrow.
  Future<void> whenThePlayerLeavesTheGame() => _tap(ScreenKeys.backHome);

  /// The player leaves the game and [after] passes.
  Future<void> whenThePlayerLeavesTheGameAnd(Duration after) async {
    await _tester.tap(find.byKey(ScreenKeys.backHome).last);
    await _tester.pump();
    await _pumpFor(after);
  }

  /// The board is still drawn.
  void thenTheBoardIsShown() => expect(find.byType(GameStage), findsOneWidget);

  /// The player opens the settings from the pause.
  Future<void> whenThePlayerOpensTheSettingsOfThePause() =>
      _tap(ScreenKeys.pauseSettings);

  /// The player goes back to the game from the pause.
  Future<void> whenThePlayerContinues() => _tap(ScreenKeys.pauseResume);

  /// The player flips the effects switch of the screen on top.
  Future<void> whenThePlayerFlipsTheEffects() => _tap(ScreenKeys.effectsSwitch);

  /// The player flips the vibration switch of the sheet on top.
  Future<void> whenThePlayerFlipsTheVibration() =>
      _tap(ScreenKeys.hapticsSwitch);

  /// The player picks [language] in how to play.
  Future<void> whenThePlayerReadsHowToPlayIn(Language language) =>
      _tap(ScreenKeys.howToLanguage(language.name));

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

  /// The player rotates tray piece [slot] 60° to the left (FIT-2).
  Future<void> whenThePlayerRotatesPieceLeft(int slot) =>
      _tap(ScreenKeys.trayRotateLeft(slot));

  /// The player rotates tray piece [slot] 60° to the right (FIT-2).
  Future<void> whenThePlayerRotatesPieceRight(int slot) =>
      _tap(ScreenKeys.trayRotateRight(slot));

  /// The player drags tray piece [slot] to an offset from the board center.
  Future<void> whenThePlayerDragsTrayPieceToBoardOffset(
    int slot,
    Offset offsetFromBoardCenter, {
    bool timed = false,
  }) async {
    final slotFinder = find.byKey(ScreenKeys.traySlot(slot));
    await _tester.ensureVisible(slotFinder);
    final from = _tester.getCenter(slotFinder);
    final boardCenter = _tester.getCenter(find.byKey(ScreenKeys.board));
    final delta = (boardCenter + offsetFromBoardCenter) - from;
    if (timed) {
      await _tester.timedDrag(
        slotFinder,
        delta,
        const Duration(milliseconds: 240),
      );
    } else {
      await _tester.drag(slotFinder, delta);
    }
    await _tester.pumpAndSettle();
  }

  /// The player drags tray piece [slot] so its middle cell lands over [cell]
  /// on a board with [figure] coordinates.
  Future<void> whenThePlayerDragsTrayPieceToCell(
    int slot,
    List<int> cell, {
    List<List<int>> pieceCells = const [
      [0, 0],
    ],
    bool timed = false,
  }) async {
    final slotFinder = find.byKey(ScreenKeys.traySlot(slot));
    await _tester.ensureVisible(slotFinder);
    final from = _tester.getCenter(slotFinder);
    final to = _fingerForBoardCell(cell, pieceCells: pieceCells);
    if (timed) {
      await _tester.timedDrag(
        slotFinder,
        to - from,
        const Duration(milliseconds: 240),
      );
    } else {
      await _tester.drag(slotFinder, to - from);
    }
    await _tester.pumpAndSettle();
  }

  /// The player drags an already-placed piece from board cell [fromCell] so its
  /// middle cell lands over [toCell] on [figure] (FIT-8).
  Future<void> whenThePlayerDragsPlacedPieceBetweenCells(
    List<int> fromCell,
    List<int> toCell, {
    List<List<int>> pieceCells = const [
      [0, 0],
    ],
  }) async {
    final from = _centreOfBoardCell(fromCell);
    final to = _fingerForBoardCell(toCell, pieceCells: pieceCells);
    await _tester.timedDragFrom(
      from,
      to - from,
      const Duration(milliseconds: 240),
    );
    await _tester.pumpAndSettle();
  }

  /// The player drags an already-placed piece from board cell [fromCell] down
  /// onto tray piece [toSlot] (removing it from the figure, FIT-8).
  Future<void> whenThePlayerDragsPlacedPieceToTray(
    List<int> fromCell,
    int toSlot,
  ) async {
    final from = _centreOfBoardCell(fromCell);
    final to = _tester.getCenter(find.byKey(ScreenKeys.traySlot(toSlot)));
    await _tester.timedDragFrom(
      from,
      to - from,
      const Duration(milliseconds: 240),
    );
    await _tester.pumpAndSettle();
  }

  /// The player drags the piece on [fromCell] to a corner of the board area,
  /// away from the figure and from the tray (FIT-8).
  Future<void> whenThePlayerDragsPlacedPieceOffTheFigure(
    List<int> fromCell,
  ) async {
    final from = _centreOfBoardCell(fromCell);
    final corner =
        _tester.getRect(find.byKey(ScreenKeys.board)).topLeft +
        const Offset(12, 12);
    await _tester.timedDragFrom(
      from,
      corner - from,
      const Duration(milliseconds: 240),
    );
    await _tester.pumpAndSettle();
  }

  /// The player drags the piece on [fromCell] towards tray piece [toSlot], and
  /// the system cancels the touch before the finger lifts (a call, a system
  /// gesture).
  Future<void> whenTheTouchIsCancelledWhileDraggingAPlacedPiece(
    List<int> fromCell,
    int toSlot,
  ) async {
    final from = _centreOfBoardCell(fromCell);
    final to = _tester.getCenter(find.byKey(ScreenKeys.traySlot(toSlot)));
    final gesture = await _tester.startGesture(from);
    await _tester.pump();
    for (var step = 0; step < 4; step++) {
      await gesture.moveBy((to - from) / 4);
      await _tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.cancel();
    await _tester.pumpAndSettle();
  }

  /// The player flicks the piece on [fromCell] to [toCell]: one pointer move
  /// covers the whole way, so the gesture is recognized far from the piece.
  Future<void> whenThePlayerFlicksPlacedPieceBetweenCells(
    List<int> fromCell,
    List<int> toCell, {
    required List<List<int>> pieceCells,
  }) async {
    final from = _centreOfBoardCell(fromCell);
    final to = _fingerForBoardCell(toCell, pieceCells: pieceCells);
    final gesture = await _tester.startGesture(from);
    await _tester.pump();
    await gesture.moveBy(to - from);
    await _tester.pump(const Duration(milliseconds: 16));
    await gesture.up();
    await _tester.pumpAndSettle();
  }

  /// Starts holding and dragging tray piece [slot] by [delta] without releasing
  /// yet, returning the live [TestGesture] so the test can inspect the overlay.
  Future<TestGesture> whenThePlayerHoldsAndDragsTrayPiece(
    int slot,
    Offset delta,
  ) async {
    final from = _tester.getCenter(find.byKey(ScreenKeys.traySlot(slot)));
    final gesture = await _tester.startGesture(from);
    _finger = from;
    await _tester.pump();
    _finger += delta;
    await gesture.moveBy(delta / 2);
    await _tester.pump(const Duration(milliseconds: 16));
    await gesture.moveBy(delta / 2);
    await _tester.pump(const Duration(milliseconds: 16));
    return gesture;
  }

  /// The player puts a finger on tray piece [slot] and does not move it.
  Future<TestGesture> whenThePlayerPressesTrayPiece(int slot) async {
    final gesture = await _tester.startGesture(
      _tester.getCenter(find.byKey(ScreenKeys.traySlot(slot))),
    );
    await _tester.pump();
    return gesture;
  }

  /// The player swipes the board one way, then the other, without lifting
  /// the finger in between steps of the same swipe; the finger stays down
  /// after the swipe that slides.
  Future<void> whenThePlayerSwipesWithoutLiftingTheFinger() async {
    for (final way in const [Offset(40, 0), Offset(-40, 0), Offset(24, 42)]) {
      final gesture = await _tester.startGesture(
        _tester.getCenter(find.byKey(ScreenKeys.board)),
      );
      await gesture.moveBy(way);
      await _tester.pumpAndSettle();
      if (_isButtonEnabled(ScreenKeys.undoButton)) {
        _held = gesture;
        return;
      }
      await gesture.up();
      await _tester.pumpAndSettle();
    }
  }

  /// The player swipes the board in [direction] and [after] passes.
  Future<void> _swipe(int direction, Duration after) async {
    final board = _stage.layout.board;
    final way = [
      for (var i = 0; i < 6; i++) Offset.fromDirection(i * math.pi / 3, 40),
    ].firstWhere((way) => board.directionOf(way) == direction);
    final gesture = await _tester.startGesture(
      _tester.getCenter(find.byKey(ScreenKeys.board)),
    );
    await gesture.moveBy(way);
    await gesture.up();
    await _tester.pump();
    await _pumpFor(after);
  }

  // The first direction whose swipe moves the tiles, or does not.
  int? _directionThat({required bool moves}) {
    final game = _tester.widget<GameScreen>(find.byType(GameScreen)).viewModel;
    return [
      for (var i = 0; i < 6; i++)
        if (game.swipeMoves(i) == moves) i,
    ].firstOrNull;
  }

  /// The player swipes toward where no tile can go and [after] passes.
  Future<void> whenThePlayerSwipesWhereNothingMovesAnd(Duration after) async {
    for (var i = 0; i < 30; i++) {
      final still = _directionThat(moves: false);
      if (still != null) {
        return _swipe(still, after);
      }
      await _swipe(_directionThat(moves: true)!, Duration.zero);
      await _tester.pumpAndSettle();
    }
    fail('Every swipe moves a tile.');
  }

  String _tilesBefore = '';

  String get _tiles =>
      [for (final cell in _gameView.board.cells) cell.label].join(',');

  /// The player swipes and, while the tiles still slide, swipes again.
  Future<void> whenThePlayerSwipesAgainWhileTheTilesSlide() async {
    await _swipe(
      _directionThat(moves: true)!,
      const Duration(milliseconds: 48),
    );
    _tilesBefore = _tiles;
    await _swipe(
      _directionThat(moves: true)!,
      const Duration(milliseconds: 16),
    );
  }

  /// The player swipes and, while the tiles still slide, takes it back.
  Future<void> whenThePlayerUndoesWhileTheTilesSlide() async {
    _tilesBefore = _tiles;
    await _swipe(
      _directionThat(moves: true)!,
      const Duration(milliseconds: 48),
    );
    await _tester.tap(find.byKey(ScreenKeys.undoButton));
    await _tester.pumpAndSettle();
  }

  /// The tiles are where they were before the swipe.
  void thenTheTilesAreBack() => expect(_tiles, _tilesBefore);

  /// The last swipe moved the tiles of the game.
  void thenTheTilesMovedAgain() => expect(_tiles, isNot(_tilesBefore));

  /// The notice over the board reads [text].
  void thenTheNoticeReads(String text) => expect(
    _tester.widget<OnixToast>(find.byKey(ScreenKeys.noticeBanner)).text,
    text,
  );

  /// The board is out of its place, shaking.
  void thenTheBoardShakes() => expect(_moving.shake, isNot(Offset.zero));

  /// The board is in its place.
  void thenTheBoardIsStill() => expect(_moving.shake, Offset.zero);

  /// How many tiles each frame drew on the board since the last drop.
  final List<int> _tilesPerFrame = [];

  /// The builds of the screen while tiles flew, one per stage it made.
  final Set<GameStage> _stagesInFlight = Set.identity();

  /// The flying tiles moved over a screen that stayed as it was.
  void thenOnlyTheTilesWereDrawnInFlight() =>
      expect(_stagesInFlight, hasLength(1));

  int get _tilesDrawn {
    final frame = _moving.cascade;
    return _moving.board.cells.fold(
      (frame?.flights.length ?? 0) + (frame?.loose.length ?? 0),
      (sum, cell) => sum + cell.fills.length,
    );
  }

  /// The player places two stacks side by side and the frames after the
  /// second one go by.
  Future<void> whenTwoStacksMeet() async {
    await whenThePlayerPicksTrayPiece(0);
    await _tapCell(const [0, 0]);
    givenASlowStorage();
    await _tester.tap(find.byKey(ScreenKeys.traySlot(1)));
    await _tester.pump();
    await _tester.tapAt(_centreOfBoardCell(const [1, 0]));
    for (var i = 0; i < 80; i++) {
      await _tester.pump(const Duration(milliseconds: 16));
      _tilesPerFrame.add(_tilesDrawn);
      if (_moving.cascade?.flights.isNotEmpty ?? false) {
        _stagesInFlight.add(_stage);
      }
    }
    await _tester.pumpAndSettle();
  }

  /// The player places the stack that completes a block and leaves the app
  /// for a minute while its tiles still fly.
  Future<void> whenThePlayerLeavesTheAppDuringACascade() async {
    await whenThePlayerPicksTrayPiece(0);
    await _tapCell(const [0, 0]);
    await _tester.tap(find.byKey(ScreenKeys.traySlot(1)));
    await _tester.pump();
    await _tester.tapAt(_centreOfBoardCell(const [1, 0]));
    await _pumpFor(const Duration(milliseconds: 320));
    givenThePhoneIsStill();
    _tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await _tester.pump(const Duration(minutes: 1));
    _tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _tester.pump(const Duration(milliseconds: 16));
  }

  /// The player hears at most [count] sounds at once.
  void thenThePlayerHearsAtMost(int count) =>
      expect(_audio.played.length, lessThanOrEqualTo(count));

  /// No tile left the board until the ten of the full block did.
  void thenTheStacksStayUntilTheBlockIsFull() {
    final full = _tilesPerFrame.indexOf(10);

    expect(full, isNonNegative);
    expect(_tilesPerFrame.take(full), everyElement(5));
  }

  /// How many cells tray piece [slot] has.
  int howManyCellsHasTrayPiece(int slot) =>
      _stage.tray.firstWhere((piece) => piece.slot == slot).cells.length;

  /// The player drops tray piece [slot] on the middle of the board and
  /// [after] passes since the finger lifted.
  Future<void> whenThePlayerDropsTrayPieceOnTheMiddleAnd(
    int slot,
    Duration after,
  ) async {
    final piece = _stage.tray.firstWhere((piece) => piece.slot == slot);
    final gesture = await _tester.startGesture(
      _tester.getCenter(find.byKey(ScreenKeys.traySlot(slot))),
    );
    await _tester.pump();
    final to = _fingerForBoardCell(const [0, 0], pieceCells: piece.cells);
    await gesture.moveTo(to);
    await _tester.pump(const Duration(milliseconds: 16));
    await gesture.up();
    await _tester.pump();
    await _pumpFor(after);
  }

  /// The player lets tray piece [slot] go over the figures of the HUD and
  /// [after] passes.
  Future<void> whenThePlayerDropsTrayPieceOffTheBoardAnd(
    int slot,
    Duration after,
  ) async {
    final from = _tester.getCenter(find.byKey(ScreenKeys.traySlot(slot)));
    final gesture = await _tester.startGesture(from);
    await _tester.pump();
    await gesture.moveTo(_tester.getTopLeft(find.byType(GameStage)));
    await _tester.pump(const Duration(milliseconds: 16));
    await gesture.up();
    await _tester.pump();
    await _pumpFor(after);
  }

  final List<String> _felt = [];

  void _listenToTheHaptics() {
    _tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          _felt.add('${call.arguments}'.split('.').last);
        }
        return null;
      },
    );
  }

  final RecordingGameAudio _audio = RecordingGameAudio();

  /// What the player felt and heard until now is forgotten.
  void givenThePhoneIsStill() {
    _felt.clear();
    _audio.played.clear();
  }

  /// The player heard exactly [sounds], in order.
  void thenThePlayerHears(List<String> sounds) => expect(_audio.played, sounds);

  /// The player heard [sounds] in this order, maybe with others in between.
  void thenThePlayerHearsInOrder(List<Object> sounds) =>
      expect(_audio.played, containsAllInOrder(sounds));

  /// The player felt exactly [touches], in order.
  void thenThePlayerFeels(List<String> touches) => expect(_felt, touches);

  /// The last touches the player felt are [touches].
  void thenThePlayerFeelsAtTheEnd(List<String> touches) =>
      expect(_felt.skip(_felt.length - touches.length), touches);

  /// The held piece is drawn at the size it has over the board.
  void thenTheHeldPieceIsFullyLifted() {
    final piece = _tester.widget<DraggedPiece>(find.byType(DraggedPiece));
    expect(piece.scale, closeTo(piece.renderer.liftScale, .001));
    expect(piece.lift, 1);
  }

  /// Tray piece [slot] is in its slot, not yet opaque.
  void thenTrayPieceIsFadingIn(int slot) {
    final look = _moving.tray.firstWhere((l) => l.piece.slot == slot);
    expect(look.drawn, isTrue);
    expect(look.entry.scale, 1);
    expect(look.entry.opacity, inExclusiveRange(0, 1));
  }

  /// The player swipes one way after another until a merge scores, and
  /// answers how many orbs flew meanwhile.
  Future<int> whenThePlayerSwipesUntilTheScoreChanges() async {
    const ways = [Offset(40, 0), Offset(24, 42), Offset(-24, 42)];
    var orbs = 0;
    _scoreBefore = _statValue('hudScore');
    for (var i = 0; i < 60; i++) {
      final gesture = await _tester.startGesture(
        _tester.getCenter(find.byKey(ScreenKeys.board)),
      );
      await gesture.moveBy(i % 7 == 6 ? -ways.first : ways[i % ways.length]);
      await gesture.up();
      for (var frame = 0; frame < 20; frame++) {
        await _tester.pump(const Duration(milliseconds: 16));
        orbs += _effectsLayer.orbsAt.length;
      }
      await _tester.pumpAndSettle();
      if (_statValue('hudScore') != _scoreBefore) {
        return orbs;
      }
    }
    fail('No swipe merged two tiles.');
  }

  String _scoreBefore = '';

  /// The player swipes one way after another until a merge sends its orb to
  /// the score.
  Future<void> whenThePlayerSwipesUntilAnOrbFlies() async {
    const ways = [Offset(40, 0), Offset(24, 42), Offset(-24, 42)];
    for (var i = 0; i < 60; i++) {
      _scoreBefore = _statValue('hudScore');
      final gesture = await _tester.startGesture(
        _tester.getCenter(find.byKey(ScreenKeys.board)),
      );
      await gesture.moveBy(i % 7 == 6 ? -ways.first : ways[i % ways.length]);
      await gesture.up();
      for (var frame = 0; frame < 40; frame++) {
        await _tester.pump(const Duration(milliseconds: 16));
        if (_effectsLayer.orbsAt.isNotEmpty) {
          return;
        }
      }
      await _tester.pumpAndSettle();
    }
    fail('No swipe merged two tiles.');
  }

  /// The score of the HUD has not changed with the move that plays.
  void thenTheScoreIsStillTheOneBefore() =>
      expect(_statValue('hudScore'), _scoreBefore);

  /// The HUD shows the score the session reports.
  void thenTheScoreIsTheOneOfTheGame() {
    final stats = _gameView.stats;
    final score = stats.firstWhere((s) => s.labelKey == 'hudScore').value;
    expect(score, isNot(_scoreBefore));
    expect(_statValue('hudScore'), score);
  }

  /// [text] floats over the stage.
  void thenThePointsFloat(String text) =>
      expect(_effectsLayer.floatsShown.map((f) => f.text), contains(text));

  /// Nothing floats over the stage.
  void thenNoPointsFloat() => expect(_effectsLayer.floatsShown, isEmpty);

  // The value the HUD shows for [labelKey], under its label.
  String _statValue(String labelKey) => _tester
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(ScreenKeys.hudFigure(labelKey)),
          matching: find.byType(Text),
        ),
      )
      .map((text) => text.data ?? text.textSpan!.toPlainText())
      .elementAt(1);

  StageEffects get _effectsLayer =>
      _tester.widget<EffectsLayer>(find.byType(EffectsLayer)).effects;

  TestGesture? _held;

  /// The player lifts the finger that is still down.
  Future<void> whenThePlayerLiftsTheFinger() async {
    await _held?.up();
    await _tester.pumpAndSettle();
  }

  /// The player taps undo and [after] passes.
  Future<void> whenThePlayerTapsUndoAnd(Duration after) async {
    await _tester.tap(find.byKey(ScreenKeys.undoButton));
    await _tester.pump();
    await _pumpFor(after);
  }

  Offset _finger = Offset.zero;

  /// Where the finger of the last held drag is.
  Offset get finger => _finger;

  /// The moving layer of the stage, as it is on screen.
  StagePainter get _moving =>
      _tester.widget<CustomPaint>(find.byKey(ScreenKeys.movingLayer)).painter!
          as StagePainter;

  /// The stage of the game screen on top.
  GameStage get _stage => _tester.widget<GameStage>(find.byType(GameStage));

  Offset _centreOfBoardCell(List<int> cell) =>
      _tester.getTopLeft(find.byType(GameStage)) +
      _stage.layout.board.centreOf(cell);

  Offset _fingerForBoardCell(
    List<int> cell, {
    required List<List<int>> pieceCells,
  }) {
    final renderer = _stage.layout.board;
    final piece = PieceView(0, pieceCells, 'red');
    final middle = dropMiddleCell(HexTopology(), pieceCells);
    // The piece is held liftY plus one cell above the finger and its target
    // is read 0.9 cell below its centre (specification §7.1).
    final below =
        OnixMotion.liftY + renderer.cellSize * (1 - OnixMotion.liftElev);
    return _centreOfBoardCell(cell) -
        renderer.pieceCellOffset(piece, middle) +
        Offset(0, below);
  }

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
  Future<void> whenThePlayerPlaysTheSolutionOf(String gameId, int level) =>
      _playSolution(gameId, level);

  Future<void> _playSolution(
    String gameId,
    int level, {
    bool settleTheLast = true,
  }) async {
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
      // The last unplaced piece of the tray is picked by itself, so a tap would
      // turn it.
      if (_gameView.tray.where((p) => !p.isPlaced).length > 1) {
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
        settles: settleTheLast || piece < solution.length - 1,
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

  /// The player plays the last piece of level 1 of Hexa Fit, whose solution
  /// is otherwise in place, and [after] passes.
  Future<void> whenTheLastFitPieceIsPlacedAnd(Duration after) async {
    await _playSolution('hexa-fit', 1, settleTheLast: false);
    await _pumpFor(after);
  }

  // Frames of 16 ms, so the steps chained on each other all run.
  Future<void> _pumpFor(Duration time) async {
    const frame = Duration(milliseconds: 16);
    for (var at = Duration.zero; at < time; at += frame) {
      await _tester.pump(frame);
    }
  }

  /// The player taps empty cells until the game ends.
  Future<void> whenThePlayerFillsTheBoard({bool settlesAtTheEnd = true}) async {
    for (var tap = 0; tap < 200; tap++) {
      final view = _gameView;
      if (view.phase != PhaseKind.playing) {
        return;
      }
      final empty = view.board.cells.firstWhere((c) => c.fills.isEmpty);
      if (view.trayUse == TrayUse.pick) {
        await whenThePlayerPicksTrayPiece(view.tray.first.slot);
      }
      final last = view.board.cells.where((c) => c.fills.isEmpty).length == 1;
      await _tapCell(empty.position, settles: settlesAtTheEnd || !last);
      if (last && !settlesAtTheEnd) {
        // The move is applied; nothing that follows it has been waited for.
        await _tester.pump();
        return;
      }
    }
  }

  /// The player continues the saved level from the level select.
  Future<void> whenThePlayerContinuesTheSavedLevel() =>
      _tap(ScreenKeys.resumeContinue);

  /// The player picks Continue in the resume-or-new-game dialog.
  Future<void> whenThePlayerResumesTheSavedGame() =>
      _tap(ScreenKeys.resumeContinue);

  /// The player picks New game in the resume-or-new-game dialog.
  Future<void> whenThePlayerStartsANewGame() => _tap(ScreenKeys.resumeNewGame);

  /// The OS moves the app to [state] (e.g. background or foreground).
  Future<void> whenTheAppLifecycleChangesTo(AppLifecycleState state) async {
    _tester.binding.handleAppLifecycleStateChanged(state);
    await _tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await _tester.pumpAndSettle();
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

  /// Taps the centre of [cell].
  Future<void> _tapCell(List<int> cell, {bool settles = true}) async {
    await _tester.tapAt(_centreOfBoardCell(cell));
    if (settles) {
      await _tester.pumpAndSettle();
    }
  }

  /// The statistic [labelKey] of the game screen shows [value].
  void thenTheStatShows(String labelKey, String value) {
    final label = const AppStrings(Language.es).text(labelKey);
    final column = find.ancestor(
      of: find.text(label),
      matching: find.byType(Column),
    );
    expect(
      find.descendant(of: column.first, matching: find.text(value)),
      findsOneWidget,
    );
  }

  /// The label of the statistic [labelKey] reads as written in the strings,
  /// without capitals (spec §2.3, §12 e).
  void thenTheStatLabelReads(String labelKey) {
    final label = const AppStrings(Language.es).text(labelKey);
    expect(find.text(label), findsOneWidget);
  }

  /// The statistic [labelKey] of the game screen does not show [value].
  void thenTheStatIsNot(String labelKey, String value) {
    final label = const AppStrings(Language.es).text(labelKey);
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

  /// Where each slot of the tray is, to compare later.
  List<Offset> whereTheTraySlotsAre() => [
    for (final slot in _stage.layout.slots) slot.centre,
  ];

  /// The slots of the tray are still [where] they were, empty ones included.
  void thenTheTraySlotsAre(List<Offset> where) {
    expect(_stage.layout.slots.map((slot) => slot.centre), where);
  }

  /// One piece is on its way between the board and its slot, at neither
  /// scale yet (spec §7.4).
  void thenOnePieceFliesBetweenTheBoardAndItsSlot() {
    final layout = _stage.layout;
    final flight = _moving.flights.single;
    expect(
      flight.scale,
      allOf(lessThan(1), greaterThan(layout.trayCell / layout.board.cellSize)),
    );
  }

  /// No piece is in flight.
  void thenNoPieceFlies() {
    expect(_moving.flights, isEmpty);
  }

  /// Tray piece [slot] is no longer in the tray.
  void thenTrayPieceIsGone(int slot) {
    expect(find.byKey(ScreenKeys.traySlot(slot)), findsNothing);
  }

  /// Both rotate-left and rotate-right buttons of tray [slot] are enabled, and
  /// meet the 48 × 48 dp touch target minimum (NFR-07b).
  void thenPieceRotationIsEnabled(int slot) {
    expect(_isButtonEnabled(ScreenKeys.trayRotateLeft(slot)), isTrue);
    expect(_isButtonEnabled(ScreenKeys.trayRotateRight(slot)), isTrue);
    for (final key in [
      ScreenKeys.trayRotateLeft(slot),
      ScreenKeys.trayRotateRight(slot),
    ]) {
      final size = _tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  }

  /// Both rotate buttons of tray [slot] are disabled while placed (FIT-7).
  void thenPieceRotationIsDisabled(int slot) {
    expect(_isButtonEnabled(ScreenKeys.trayRotateLeft(slot)), isFalse);
    expect(_isButtonEnabled(ScreenKeys.trayRotateRight(slot)), isFalse);
  }

  /// The floating dragged-piece overlay is visible on screen.
  void thenDraggedPieceOverlayIsShown() {
    expect(find.byKey(ScreenKeys.draggedPiece), findsOneWidget);
  }

  /// The lifted piece is drawn at the board's scale, [OnixMotion.liftY] plus
  /// one board cell above the finger at [finger] (specification §7.1).
  void thenTheLiftedPieceIsAboveTheFinger(Offset finger) {
    final piece = _tester.widget<DraggedPiece>(find.byType(DraggedPiece));
    final origin = _tester.getTopLeft(find.byKey(ScreenKeys.draggedPiece));
    final rise = OnixMotion.liftY + piece.renderer.cellSize;
    expect(piece.scale, closeTo(1, 0.001));
    expect(
      origin + piece.center,
      offsetMoreOrLessEquals(finger.translate(0, -rise)),
    );
  }

  /// The floating dragged-piece overlay is no longer on screen.
  void thenDraggedPieceOverlayIsGone() {
    expect(find.byKey(ScreenKeys.draggedPiece), findsNothing);
  }

  /// The Continue card is shown on the home screen.
  void thenContinueCardIsShown() {
    expect(find.byKey(ScreenKeys.continueCard), findsOneWidget);
  }

  /// The home screen offers no game to continue.
  void thenContinueCardIsHidden() {
    expect(find.byKey(ScreenKeys.continueCard), findsNothing);
  }

  /// The home card of [gameId] shows a saved-game badge.
  Future<void> thenTheSavedBadgeIsShownFor(String gameId) async {
    await _showCard(gameId);
    expect(find.byKey(ScreenKeys.savedGameBadge(gameId)), findsOneWidget);
  }

  /// The home card of [gameId] has no saved-game badge.
  Future<void> thenTheSavedBadgeIsHiddenFor(String gameId) async {
    await _showCard(gameId);
    expect(find.byKey(ScreenKeys.savedGameBadge(gameId)), findsNothing);
  }

  /// The level select offers to continue the saved level.
  void thenLevelSelectContinueIsShown() {
    expect(find.byKey(ScreenKeys.resumeContinue), findsOneWidget);
  }

  /// A saved game for [gameId] is persisted in the local SQLite database.
  Future<void> thenASavedGameExistsFor(String gameId) async {
    final db = _database!;
    final repo = DriftSavedGameRepository(db);
    expect(await repo.hasSaved(ProgressOwner.guest(), gameId), isTrue);
  }

  bool _isButtonEnabled(Key key) {
    final finder = find.byKey(key);
    if (finder.evaluate().isEmpty) {
      return false;
    }
    return switch (_tester.widget(finder)) {
      final OnixIconButton button => button.onPressed != null,
      final IconButton button => button.onPressed != null,
      final TurnArrow arrow => arrow.onPressed != null,
      _ => false,
    };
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

  /// The screen of the open-source licenses is on top.
  void thenTheLicensesAreShown() {
    expect(find.byKey(ScreenKeys.licenses), findsOneWidget);
  }

  /// The list reaches each of the [packages] the license registry holds.
  Future<void> thenThePackagesAreListed(List<String> packages) async {
    for (final package in packages) {
      await _scrollTo(ScreenKeys.licenses, ScreenKeys.license(package));
      expect(find.byKey(ScreenKeys.license(package)), findsOneWidget);
    }
  }

  /// The player opens the license of [package].
  Future<void> whenThePlayerOpensTheLicenseOf(String package) async {
    await _scrollTo(ScreenKeys.licenses, ScreenKeys.license(package));
    await _tap(ScreenKeys.license(package));
  }

  /// [text] is on the screen.
  void thenTheTextIsShown(String text) =>
      expect(find.text(text), findsOneWidget);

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

  /// The settings are on top, with no pause over them.
  void thenTheSettingsCoverThePause() {
    expect(find.byKey(ScreenKeys.settings).hitTestable(), findsOneWidget);
    expect(find.byKey(ScreenKeys.pauseMenu), findsNothing);
  }

  /// The pause menu is open.
  void thenThePauseMenuIsShown() {
    expect(find.byKey(ScreenKeys.pauseMenu), findsOneWidget);
  }

  /// The pause sheet has every option and switch, each at least 48 high.
  void thenThePauseSheetIsComplete() {
    for (final key in [
      ScreenKeys.pauseResume,
      ScreenKeys.pauseHowToPlay,
      ScreenKeys.pauseRestart,
      ScreenKeys.pauseQuit,
      ScreenKeys.pauseSettings,
      ScreenKeys.musicSwitch,
      ScreenKeys.effectsSwitch,
      ScreenKeys.hapticsSwitch,
    ]) {
      expect(
        _tester.getSize(find.byKey(key)).height,
        greaterThanOrEqualTo(48),
        reason: '$key',
      );
    }
  }

  /// The vibration is stored [on] or off.
  Future<void> thenTheVibrationIsStored({required bool on}) async {
    expect((await _preferences.load()).hapticsOn, on);
  }

  /// How to play has three sections in [language], the last one the text of
  /// [endKey] with [args].
  void thenHowToPlayReads(
    Language language, {
    required List<String> headings,
    required String endKey,
    Map<String, Object> args = const {},
  }) {
    final strings = AppStrings(language);
    final sheet = find.byKey(ScreenKeys.howToPlay);
    for (final text in [
      for (final key in headings) strings.text(key),
      strings.text(endKey, args),
    ]) {
      expect(
        find.descendant(of: sheet, matching: find.text(text)),
        findsOneWidget,
      );
    }
  }

  /// No result is on screen yet: the last move is still playing.
  void thenNoResultIsShownYet() {
    expect(find.byKey(ScreenKeys.resultPanel), findsNothing);
    expect(_gameView.phase, isNot(PhaseKind.playing));
  }

  /// The result sheet says [titleKey] and [leadKey] and has a row for each
  /// of [rows], with its value.
  void thenTheResultReads({
    required String titleKey,
    required String leadKey,
    required Map<String, String> rows,
    Map<String, Object> leadArgs = const {},
  }) {
    const strings = AppStrings(Language.es);
    final sheet = find.byKey(ScreenKeys.resultPanel);
    for (final text in [
      strings.text(titleKey),
      strings.text(leadKey, leadArgs),
      for (final MapEntry(key: label, value: value) in rows.entries) ...[
        strings.text(label),
        value,
      ],
    ]) {
      expect(
        find.descendant(of: sheet, matching: find.text(text)),
        findsWidgets,
        reason: '$text in ${_textsOf(sheet)}',
      );
    }
  }

  List<String?> _textsOf(Finder parent) => [
    for (final text in _tester.widgetList<Text>(
      find.descendant(of: parent, matching: find.byType(Text)),
    ))
      text.data,
  ];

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

  /// The game screen plays level [level]: its subtitle names it.
  void thenTheLevelIsOpen(int level) {
    final subtitle = _tester.widget<Text>(find.byKey(ScreenKeys.hudSubtitle));
    final levelName = const AppStrings(Language.es)
        .text('hudLevel', {'n': level});
    expect(subtitle.data, levelName);
  }

  /// The game bar and the figures read as spec §6.3 says in [language]:
  /// back to home, the game [name], the subtitle of [level] (free play
  /// without one), undo and redo only where the game offers them, pause
  /// and no how-to-play button, every button 48 × 48 and the bar 52 high;
  /// then the labels of [figures], left to right, in a row 66 high.
  void thenTheHudReads(
    Language language, {
    required String name,
    required List<String> figures,
    required bool undo,
    required bool redo,
    int? level,
  }) {
    final strings = AppStrings(language);
    expect(_tester.getSize(find.byKey(ScreenKeys.hudBar)).height, 52);
    expect(find.text(strings.text(name)), findsOneWidget);
    expect(
      _tester.widget<Text>(find.byKey(ScreenKeys.hudSubtitle)).data,
      level == null
          ? strings.text('hudFreePlay')
          : strings.text('hudLevel', {'n': level}),
    );
    expect(find.bySemanticsLabel(strings.text('hudBackHome')), findsOneWidget);
    expect(
      find.byKey(ScreenKeys.undoButton),
      undo ? findsOneWidget : findsNothing,
    );
    expect(
      find.byKey(ScreenKeys.redoButton),
      redo ? findsOneWidget : findsNothing,
    );
    expect(find.byKey(ScreenKeys.howToPlayButton), findsNothing);
    for (final key in [
      ScreenKeys.backHome,
      ScreenKeys.pauseButton,
      if (undo) ScreenKeys.undoButton,
      if (redo) ScreenKeys.redoButton,
    ]) {
      final size = _tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    expect(_tester.getSize(find.byKey(ScreenKeys.hudFigures)).height, 66);
    var left = double.negativeInfinity;
    for (final key in figures) {
      final label = find.descendant(
        of: find.byKey(ScreenKeys.hudFigure(key)),
        matching: find.text(strings.text(key)),
      );
      expect(label, findsOneWidget);
      final x = _tester.getTopLeft(label).dx;
      expect(x, greaterThan(left));
      left = x;
    }
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              ScreenKeys.hudFigurePrefix,
            ),
      ),
      findsNWidgets(figures.length),
    );
  }

  /// The stars column shows [stars] of three still in play, for screen
  /// readers too (spec §6.3, NFR-07c).
  void thenTheStarsInPlayAre(Language language, int stars) {
    expect(
      find.bySemanticsLabel(
        AppStrings(language).text('hudStarsInPlay', {'n': stars}),
      ),
      findsOneWidget,
    );
  }

  /// No game screen is on top.
  void thenNoGameScreenIsShown() {
    expect(find.byKey(ScreenKeys.game), findsNothing);
  }

  /// The screen of a game is on top.
  void thenTheGameScreenIsShown() {
    expect(find.byKey(ScreenKeys.game), findsOneWidget);
  }

  /// One card per game, in [games] order, from left to right.
  Future<void> thenEveryGameHasACard() async {
    for (final id in games) {
      await _showCard(id);
      expect(find.byKey(ScreenKeys.gameCard(id)), findsOneWidget);
    }
    expect(find.byKey(ScreenKeys.carouselDot(games.length - 1)), findsOne);
  }

  /// Every card shows its Play button, in [games] order, one dot each.
  Future<void> thenEveryGameHasAPlayButtonInOrder() async {
    for (final (index, id) in games.indexed) {
      await _showCard(id);
      expect(find.byKey(ScreenKeys.gamePlay(id)), findsOneWidget);
      thenTheActiveDotIs(index);
    }
  }

  /// The dot [index] of the carousel is the active one: 18 wide, the
  /// others 6 (spec §2.4).
  void thenTheActiveDotIs(int index) {
    for (var i = 0; i < games.length; i++) {
      final width = _tester.getSize(find.byKey(ScreenKeys.carouselDot(i)));
      expect(width.width, i == index ? 18 : 6);
    }
  }

  /// The Continue card shows [subtitle] under its title.
  void thenTheContinueCardSays(String subtitle) {
    expect(
      find.descendant(
        of: find.byKey(ScreenKeys.continueCard),
        matching: find.text(subtitle),
      ),
      findsOneWidget,
    );
  }

  /// The home shows no Continue card.
  void thenContinueIsHidden() {
    expect(find.byKey(ScreenKeys.continueCard), findsNothing);
  }

  /// The ranking, account and settings buttons of the home are 48 × 48.
  void thenTheHomeButtonsAreLargeEnough() {
    for (final key in [
      ScreenKeys.leaderboardButton,
      ScreenKeys.homeSyncChip,
      ScreenKeys.settingsButton,
    ]) {
      expect(_tester.getSize(find.byKey(key)), const Size(48, 48));
    }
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

  /// The player signs in with [email] and is back on the home screen.
  Future<void> whenThePlayerSignsInAs(String email) async {
    await whenThePlayerOpensTheAccount();
    await whenThePlayerEnters(ScreenKeys.accountEmailField, email);
    await whenThePlayerEnters(
      ScreenKeys.accountPasswordField,
      'correct horse battery staple',
    );
    await whenThePlayerSubmitsTheAccountForm();
  }

  /// The player signs out and goes back to the home screen.
  Future<void> whenThePlayerSignsOut() async {
    await whenThePlayerOpensTheAccount();
    await _tap(ScreenKeys.accountSignOutButton);
    await _tester.tap(find.byIcon(Icons.close));
    await _tester.pumpAndSettle();
  }

  /// The player places a piece of Hexa Lines and quits the game.
  Future<void> whenThePlayerLeavesALinesGameHalfway() async {
    await whenThePlayerOpensTheGame('hexa-lines');
    await whenThePlayerPicksTrayPiece(0);
    await whenThePlayerTapsTheMiddleOfTheBoard();
    await whenThePlayerPausesAndQuits();
  }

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

  /// A backend whose every ranking holds [players], after [failures] failed
  /// answers.
  AppTestApi givenARankingOf({required int players, int failures = 0}) {
    var left = failures;
    return givenBackend((request) async {
      if (_rankingDown) {
        throw const HttpTransportException(
          HttpTransportFailure.offline,
          'Network down',
        );
      }
      final levels = request.uri.path.endsWith('/levels');
      if (!levels && request.uri.path.contains('/leaderboards/')) {
        if (left > 0) {
          left--;
          return (
            statusCode: 500,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': false,
              'error': {'code': 'INTERNAL_ERROR', 'message': 'down'},
              'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
            }),
          );
        }
      }
      return (
        statusCode: 200,
        headers: const <String, String>{},
        body: jsonEncode({
          'success': true,
          'data': levels
              ? {
                  'syncedAt': '2026-12-08T12:00:00.000Z',
                  'levels': const <Object>[],
                }
              : {
                  'gameId': request.uri.pathSegments.last,
                  'entries': [
                    for (var rank = 1; rank <= players; rank++)
                      {
                        'rank': rank,
                        'userId':
                            '550e8400-e29b-41d4-a716-${'$rank'.padLeft(12, '0')}',
                        'username': 'player$rank',
                        'stats': {
                          'score': 1000 - rank,
                          'stars': 3,
                          'moves': 9,
                          'seconds': 40,
                          'levelsCompleted': 2,
                        },
                        'achievedAt': '2026-12-01T10:00:00.000Z',
                      },
                  ],
                },
          'meta': {
            'timestamp': '2026-12-08T12:00:00.000Z',
            'pagination': {'limit': 50, 'offset': 0, 'total': players},
          },
        }),
      );
    });
  }

  /// The podium holds exactly [names], from first to third place.
  void thenThePodiumShows(List<String> names) {
    for (var place = 1; place <= 3; place++) {
      final found = find.byKey(ScreenKeys.podiumPlace(place));
      if (place > names.length) {
        expect(found, findsNothing);
        continue;
      }
      expect(
        find.descendant(of: found, matching: find.text(names[place - 1])),
        findsOneWidget,
      );
    }
  }

  /// Scrolls the ranking until the row of [rank] is on screen.
  Future<void> whenThePlayerScrollsToRank(int rank) async {
    await _tester.scrollUntilVisible(
      find.byKey(ScreenKeys.leaderboardRow(rank)),
      80,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _tester.pumpAndSettle();
  }

  /// The first row of the table is the one of [rank].
  void thenTheTableStartsAt(int rank) {
    expect(find.byKey(ScreenKeys.leaderboardRow(rank)), findsOneWidget);
    expect(find.byKey(ScreenKeys.leaderboardRow(rank - 1)), findsNothing);
  }

  /// No table is shown under the podium.
  void thenThereIsNoTable() =>
      expect(find.byKey(ScreenKeys.leaderboardTable), findsNothing);

  /// The button that loads the next page is at the end of the list.
  Future<void> thenMorePlayersAreOffered() async {
    await _scrollTo(ScreenKeys.leaderboard, ScreenKeys.leaderboardLoadMore);
    expect(find.byKey(ScreenKeys.leaderboardLoadMore), findsOneWidget);
  }

  /// The player asks for the ranking again after it failed.
  Future<void> whenThePlayerRetriesTheLeaderboard() =>
      _tap(ScreenKeys.leaderboardRetry);

  /// The player opens the level picker and taps level [number].
  Future<void> whenThePlayerPicksTheRankingLevel(int number) async {
    await _tap(ScreenKeys.leaderboardLevelPicker);
    await _tap(ScreenKeys.level(number));
  }

  /// The level button of the ranking names level [number].
  void thenTheRankingLevelIs(int number) => expect(
    find.descendant(
      of: find.byKey(ScreenKeys.leaderboardLevelPicker),
      matching: find.textContaining('$number'),
    ),
    findsOneWidget,
  );

  /// The player types an email and a password and asks to see the password.
  Future<void> whenThePlayerShowsThePassword(String password) async {
    await _tester.enterText(
      find.byKey(ScreenKeys.accountPasswordField),
      password,
    );
    await _tap(ScreenKeys.accountShowPassword);
  }

  /// The password field shows what was typed.
  void thenThePasswordIsReadable() => expect(
    _tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(ScreenKeys.accountPasswordField),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText,
    isFalse,
  );

  /// The rosette of the account says who is on its centre tile.
  void thenTheRosetteShows(String initial) =>
      expect(find.byKey(ScreenKeys.accountRosette(initial)), findsOneWidget);

  /// [time] goes by, frame by frame.
  Future<void> whenTimePasses(Duration time) => _pumpFor(time);

  /// The board says [title] and [reason] while its tiles go dark.
  void thenTheDefeatIsExplained({
    required String title,
    required String reason,
  }) {
    final message = find.byKey(ScreenKeys.defeatMessage);
    for (final text in [title, reason]) {
      expect(
        find.descendant(of: message, matching: find.text(text)),
        findsOneWidget,
      );
    }
  }

  /// The mark and the name are on screen, and the home screen is not.
  void thenTheLoadingScreenIsShown() {
    expect(find.byKey(ScreenKeys.splash), findsOneWidget);
    expect(find.byKey(ScreenKeys.home), findsNothing);
  }

  /// The sheet of the result has not risen.
  void thenNoSheetIsUpYet() =>
      expect(find.byKey(ScreenKeys.resultPanel), findsNothing);

  /// The player taps the board of a lost game.
  Future<void> whenThePlayerTapsTheLostBoard() async {
    final view = _gameView;
    await _tapCell(view.board.cells.first.position, settles: false);
  }

  /// Everything that was moving stops.
  Future<void> whenTheGameSettles() => _tester.pumpAndSettle();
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
  final List<void Function()> _actions = [];

  @override
  void whenOnline(void Function() action) => _actions.add(action);

  void returns() {
    for (final action in _actions) {
      action();
    }
  }
}
