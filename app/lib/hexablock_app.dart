import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'account/account_screen.dart';
import 'common/how_to_play.dart';
import 'common/onix/onix_route.dart';
import 'common/onix/sync_icon.dart';
import 'common/pause_menu.dart';
import 'common/touch_feedback.dart';
import 'game/game_screen.dart';
import 'game/level_select_screen.dart';
import 'home/home_screen.dart';
import 'l10n/app_strings.dart';
import 'leaderboard/leaderboard_screen.dart';
import 'platform/game_feedback.dart';
import 'platform/game_sounds.dart';
import 'platform/phone_vibration.dart';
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
    this.account,
    this.leaderboard,
    required this.renderer,
    required this.topology,
    required this.sounds,
    this.renderers = const {},
    this.previews = const {},
    this.levelSelectHints = const {},
    this.howTo = const {},
    this.timedGameIds = const {},
    this.rowGameIds = const {},
    super.key,
  });

  /// How each game is played, by game id (FR-17).
  final Map<String, HowToPlay> howTo;

  /// The hint translation key on the level select of each level game.
  final Map<String, String> levelSelectHints;

  /// Game ids whose per-level leaderboard displays elapsed time.
  final Set<String> timedGameIds;

  /// The games that clear whole rows of cells, whose board frames the rows a
  /// held piece would fill.
  final Set<String> rowGameIds;

  /// The preferences.
  final SettingsViewModel settings;

  /// The game cards.
  final HomeViewModel home;

  /// The level selector of level-based games.
  final LevelSelectViewModel levelSelect;

  /// The active game session view model.
  final GameViewModel game;

  /// Optional account view model (FR-11, FR-12).
  final AccountViewModel? account;

  /// Optional leaderboard view model (FR-13).
  final LeaderboardViewModel? leaderboard;

  /// Draws the board's cells.
  final IBoardRenderer renderer;

  /// The renderer of each game that draws its tiles its own way, by game id;
  /// the others use [renderer] (C-31).
  final Map<String, IBoardRenderer> renderers;

  /// The geometry of the board.
  final ITopology topology;

  /// The sounds of the controls and the games (FR-09).
  final GameSounds sounds;

  /// The thumbnail board of each game's home card, by game id (spec §6.2).
  final Map<String, BoardView> previews;

  @override
  State<HexaBlockApp> createState() => _HexaBlockAppState();
}

class _HexaBlockAppState extends State<HexaBlockApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  late final GameFeedback _feedback = GameFeedback([
    PhoneVibration(hapticsOn: () => widget.settings.current.hapticsOn),
    widget.sounds,
  ]);

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_redraw);
    widget.sounds.prepareFor('');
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
      OnixRoute<void>(builder: (_) => screen),
    );
  }

  Future<void> _openSettings() => _push(
    SettingsScreen(
      viewModel: widget.settings,
      account: widget.account,
      onOpenAccount: widget.account == null
          ? null
          : () => unawaited(_openAccount()),
    ),
  );

  Future<void> _openAccount() async {
    final account = widget.account;
    if (account == null) {
      return;
    }
    await _push(
      AccountScreen(
        viewModel: account,
        onSignedIn: () => unawaited(widget.home.load(triggerSync: false)),
      ),
    );
    await widget.home.load(triggerSync: false);
  }

  Future<void> _openLeaderboard([String? gameId]) async {
    final leaderboard = widget.leaderboard;
    if (leaderboard == null) {
      return;
    }
    await _push(
      LeaderboardScreen(
        viewModel: leaderboard,
        games: widget.home.games,
        timedGameIds: widget.timedGameIds,
        initialGameId: gameId,
      ),
    );
  }

  Future<void> _openGameSession({
    required String gameId,
    required String nameKey,
    String levelId = '',
    int? levelNumber,
    bool continueSaved = false,
  }) async {
    widget.sounds.prepareFor(gameId);
    _feedback.give(GameMoment.screen);
    await _push(
      GameScreen(
        viewModel: widget.game,
        feedback: _feedback,
        renderer: widget.renderers[gameId] ?? widget.renderer,
        topology: widget.topology,
        gameId: gameId,
        nameKey: nameKey,
        levelId: levelId,
        levelNumber: levelNumber,
        continueSaved: continueSaved,
        settings: widget.settings,
        howTo: widget.howTo[gameId],
        showHowToFirst: !widget.settings.current.hasSeenHowTo(gameId),
        onHowToShown: () => unawaited(widget.settings.markHowToSeen(gameId)),
        onOpenSettings: () => unawaited(_openSettings()),
        best: _bestScoreOf(gameId),
        framesRows: widget.rowGameIds.contains(gameId),
        syncLook: () => syncLookOf(
          signedIn: widget.home.account.isSignedIn,
          syncing: widget.home.isSyncing,
          status: widget.home.syncStatus,
        ),
        syncChanges: widget.home,
      ),
    );
    await widget.home.load();
  }

  int _bestScoreOf(String gameId) {
    for (final game in widget.home.games) {
      if (game.gameId == gameId) {
        return game.best['score'] ?? 0;
      }
    }
    return 0;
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
        settings: widget.settings,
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
        child: FeedbackScope(
          feedback: _feedback,
          child: child ?? const SizedBox(),
        ),
      ),
      home: HomeScreen(
        viewModel: widget.home,
        onOpenSettings: () => unawaited(_openSettings()),
        onOpenGame: (game) => unawaited(_openGame(game)),
        onContinue: () => unawaited(_continueLastGame()),
        onOpenAccount: widget.account == null
            ? null
            : () => unawaited(_openAccount()),
        onOpenLeaderboard: widget.leaderboard == null
            ? null
            : () => unawaited(_openLeaderboard()),
        previews: widget.previews,
        renderers: {
          for (final gameId in widget.previews.keys)
            gameId: widget.renderers[gameId] ?? widget.renderer,
        },
      ),
    );
  }
}
