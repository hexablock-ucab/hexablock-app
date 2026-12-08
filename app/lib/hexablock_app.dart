import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'common/how_to_play.dart';
import 'common/pause_menu.dart';
import 'game/game_screen.dart';
import 'game/level_select_screen.dart';
import 'home/home_screen.dart';
import 'l10n/app_strings.dart';
import 'rendering/board_renderer.dart';
import 'settings/settings_screen.dart';
import 'theme/hexablock_theme.dart';

/// The root widget of HexaBlock Suite. It follows the preferences, so a new
/// language or theme applies to every screen at once (FR-10, FR-18).
class HexaBlockApp extends StatefulWidget {
  /// Creates the app with the view models the composition root wired.
  const HexaBlockApp({
    required this.settings,
    required this.home,
    required this.levelSelect,
    required this.game,
    required this.renderer,
    required this.topology,
    this.levelSelectHints = const {},
    this.howTo = const {},
    super.key,
  });

  /// How each game is played, by game id (FR-17).
  final Map<String, HowToPlay> howTo;

  /// The hint translation key on the level select of each level game.
  final Map<String, String> levelSelectHints;

  /// The preferences.
  final SettingsViewModel settings;

  /// The game cards.
  final HomeViewModel home;

  /// The level selector of level-based games.
  final LevelSelectViewModel levelSelect;

  /// The active game session view model.
  final GameViewModel game;

  /// Draws the board's cells.
  final IBoardRenderer renderer;

  /// The geometry of the board.
  final ITopology topology;

  @override
  State<HexaBlockApp> createState() => _HexaBlockAppState();
}

class _HexaBlockAppState extends State<HexaBlockApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_redraw);
    unawaited(widget.settings.load());
    unawaited(widget.home.load());
  }

  @override
  void dispose() {
    widget.settings.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  Future<void> _push(Widget screen) async {
    await _navigator.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  Future<void> _openSettings() =>
      _push(SettingsScreen(viewModel: widget.settings));

  Future<void> _openGameSession({
    required String gameId,
    required String nameKey,
    String levelId = '',
    int? levelNumber,
    bool continueSaved = false,
  }) async {
    await _push(
      GameScreen(
        viewModel: widget.game,
        renderer: widget.renderer,
        topology: widget.topology,
        gameId: gameId,
        nameKey: nameKey,
        levelId: levelId,
        levelNumber: levelNumber,
        continueSaved: continueSaved,
        symbols: widget.settings.current.tileSymbols,
        howTo: widget.howTo[gameId],
        showHowToFirst: !widget.settings.current.hasSeenHowTo(gameId),
        onHowToShown: () => unawaited(widget.settings.markHowToSeen(gameId)),
        onOpenSettings: () => unawaited(_openSettings()),
      ),
    );
    await widget.home.load();
  }

  Future<void> _openGame(GameSummary game) async {
    if (!game.hasLevels) {
      var resume = false;
      if (game.hasSavedGame) {
        final navContext = _navigator.currentContext;
        if (navContext == null) {
          return;
        }
        final gameName = AppStrings(widget.settings.current.language)
            .text(game.nameKey);
        final choice = await showResumeOrNewDialog(
          navContext,
          gameName: gameName,
        );
        if (choice == null) {
          return;
        }
        resume = choice == ResumeChoice.continueSaved;
      }
      await _openGameSession(
        gameId: game.gameId,
        nameKey: game.nameKey,
        continueSaved: resume,
      );
      return;
    }
    await _push(
      LevelSelectScreen(
        gameId: game.gameId,
        nameKey: game.nameKey,
        hintKey: widget.levelSelectHints[game.gameId] ?? '',
        viewModel: widget.levelSelect,
        howTo: widget.howTo[game.gameId],
        onContinueSaved: () async {
          await _openGameSession(
            gameId: game.gameId,
            nameKey: game.nameKey,
            continueSaved: true,
          );
          await widget.levelSelect.load(game.gameId);
        },
        onPlay: (level) async {
          var resume = false;
          if (level.hasSavedGame) {
            final navContext = _navigator.currentContext;
            if (navContext == null) {
              return;
            }
            final gameName = AppStrings(widget.settings.current.language)
                .text(game.nameKey);
            final choice = await showResumeOrNewDialog(
              navContext,
              gameName: gameName,
              levelNumber: level.number,
            );
            if (choice == null) {
              return;
            }
            resume = choice == ResumeChoice.continueSaved;
          }
          await _openGameSession(
            gameId: game.gameId,
            nameKey: game.nameKey,
            levelId: level.levelId,
            levelNumber: level.number,
            continueSaved: resume,
          );
          await widget.levelSelect.load(game.gameId);
        },
      ),
    );
    await widget.home.load();
  }

  Future<void> _continueLastGame() async {
    final last = widget.home.lastPlayed;
    if (last == null) {
      return;
    }
    await _openGameSession(
      gameId: last.gameId,
      nameKey: last.nameKey,
      continueSaved: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferences = widget.settings.current;
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'HexaBlock Suite',
      theme: HexaBlockTheme.light(),
      darkTheme: HexaBlockTheme.dark(),
      themeMode: switch (preferences.theme) {
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
        ThemeChoice.system => ThemeMode.system,
      },
      builder: (context, child) => StringsScope(
        strings: AppStrings(preferences.language),
        child: child ?? const SizedBox(),
      ),
      home: HomeScreen(
        viewModel: widget.home,
        onOpenSettings: () => unawaited(_openSettings()),
        onOpenGame: (game) => unawaited(_openGame(game)),
        onContinue: () => unawaited(_continueLastGame()),
      ),
    );
  }
}
