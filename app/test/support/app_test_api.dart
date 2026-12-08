import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/l10n/app_strings.dart';
import 'package:hexablock_app/rendering/hex_board_renderer.dart';
import 'package:hexablock_app/screen_keys.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import 'fixed_clock.dart';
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
  Preferences? _saved;
  bool _newToTheGames = false;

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
        clock: FixedClock(DateTime.utc(2026, 12, 8, 12)),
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
    required List<List<int>> figure,
    List<List<int>> pieceCells = const [
      [0, 0],
    ],
    bool timed = false,
  }) async {
    final slotFinder = find.byKey(ScreenKeys.traySlot(slot));
    await _tester.ensureVisible(slotFinder);
    final from = _tester.getCenter(slotFinder);
    final to = _fingerForBoardCell(
      cell,
      figure: figure,
      pieceCells: pieceCells,
    );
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
    required List<List<int>> figure,
    List<List<int>> pieceCells = const [
      [0, 0],
    ],
  }) async {
    final from = _centreOfBoardCell(fromCell, figure: figure);
    final to = _fingerForBoardCell(
      toCell,
      figure: figure,
      pieceCells: pieceCells,
    );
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
    int toSlot, {
    required List<List<int>> figure,
  }) async {
    final from = _centreOfBoardCell(fromCell, figure: figure);
    final to = _tester.getCenter(find.byKey(ScreenKeys.traySlot(toSlot)));
    await _tester.timedDragFrom(
      from,
      to - from,
      const Duration(milliseconds: 240),
    );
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
    await _tester.pump();
    await gesture.moveBy(delta / 2);
    await _tester.pump(const Duration(milliseconds: 16));
    await gesture.moveBy(delta / 2);
    await _tester.pump(const Duration(milliseconds: 16));
    return gesture;
  }

  Offset _centreOfBoardCell(List<int> cell, {required List<List<int>> figure}) {
    final rect = _tester.getRect(find.byKey(ScreenKeys.board));
    final board = BoardView([
      for (final c in figure) CellView(c, const [], '', const []),
    ]);
    final renderer = HexBoardRenderer.fit(board, rect.size);
    return rect.topLeft + renderer.centreOf(cell);
  }

  Offset _fingerForBoardCell(
    List<int> cell, {
    required List<List<int>> figure,
    required List<List<int>> pieceCells,
  }) {
    final rect = _tester.getRect(find.byKey(ScreenKeys.board));
    final board = BoardView([
      for (final c in figure) CellView(c, const [], '', const []),
    ]);
    final renderer = HexBoardRenderer.fit(board, rect.size);
    final piece = PieceView(0, pieceCells, 'red');
    final middle = dropMiddleCell(pieceCells);
    final visualLocal =
        renderer.centreOf(cell) - renderer.pieceCellOffset(piece, middle);
    return rect.topLeft + visualLocal.translate(0, 44);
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

  /// The floating dragged-piece overlay is no longer on screen.
  void thenDraggedPieceOverlayIsGone() {
    expect(find.byKey(ScreenKeys.draggedPiece), findsNothing);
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
}
