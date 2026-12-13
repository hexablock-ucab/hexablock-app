import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'account/account_screen.dart';
import 'common/onix/onix_route.dart';
import 'common/onix/sync_icon.dart';
import 'common/touch_feedback.dart';
import 'game/effects/effect_animator.dart';
import 'game/game_screen.dart';
import 'game/level_select_screen.dart';
import 'game/level_tile_look.dart';
import 'home/game_entry_screen.dart';
import 'home/home_screen.dart';
import 'l10n/app_strings.dart';
import 'launch/splash_screen.dart';
import 'leaderboard/leaderboard_screen.dart';
import 'platform/game_feedback.dart';
import 'platform/game_sounds.dart';
import 'platform/haptic_device.dart';
import 'platform/phone_vibration.dart';
import 'rendering/board_renderer.dart';
import 'settings/settings_screen.dart';
import 'theme/hexablock_theme.dart';
import 'variants/variant_presentation.dart';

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
    required this.animators,
    required this.sounds,
    this.haptics = const SystemHaptics(),
    this.renderers = const {},
    this.variants = const {},
    this.showsSplash = false,
    super.key,
  });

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

  /// How each game is shown, by game id.
  final Map<String, VariantPresentation> variants;

  /// The renderer of each game that draws its tiles its own way, by game id;
  /// the others use [renderer] (C-31).
  final Map<String, IBoardRenderer> renderers;

  /// Draws the board's cells of the games without a renderer of their own.
  final IBoardRenderer renderer;

  /// Whether the app opens on its loading screen (spec §6.8).
  final bool showsSplash;

  /// The geometry of the board.
  final ITopology topology;

  /// The motions of the game screen.
  final IAnimatorCatalog animators;

  /// The sounds of the controls and the games (FR-09).
  final GameSounds sounds;

  /// What the player feels in the games.
  final IHapticDevice haptics;

  @override
  State<HexaBlockApp> createState() => _HexaBlockAppState();
}

class _HexaBlockAppState extends State<HexaBlockApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  late final GameFeedback _feedback = GameFeedback([
    PhoneVibration(
      widget.haptics,
      hapticsOn: () => widget.settings.current.hapticsOn,
    ),
    widget.sounds,
  ]);

  late final Future<void> _ready;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_redraw);
    widget.sounds.prepareFor('');
    _ready = widget.home.load();
    _loading = widget.showsSplash;
  }

  @override
  void dispose() {
    widget.settings.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  // With [replace] the screen takes the place of the one on top.
  Future<void> _push(Widget screen, {bool replace = false}) async {
    final route = OnixRoute<void>(builder: (_) => screen);
    final navigator = _navigator.currentState;
    await (replace
        ? navigator?.pushReplacement<void, void>(route)
        : navigator?.push(route));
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
        miniatures: {
          for (final MapEntry(:key, :value) in widget.variants.entries)
            key: value.miniature,
        },
        levelTiles: {
          for (final MapEntry(:key, :value) in widget.variants.entries)
            key: ?value.levelSelect?.tile,
        },
        timedGameIds: {
          for (final MapEntry(:key, :value) in widget.variants.entries)
            if (value.timed) key,
        },
        initialGameId: gameId,
        isSignedIn: () => widget.home.account.isSignedIn,
        onOpenAccount: widget.account == null ? null : _openAccount,
      ),
    );
  }

  Future<void> _openGameSession({
    required String gameId,
    required String nameKey,
    String levelId = '',
    bool continueSaved = false,
    bool replace = false,
  }) async {
    widget.sounds.prepareFor(gameId);
    _feedback.give(GameMoment.screen);
    await _push(
      replace: replace,
      GameScreen(
        viewModel: widget.game,
        defeat: widget.variants[gameId]?.defeat,
        feedback: _feedback,
        renderer: _rendererOf(gameId),
        topology: widget.topology,
        animators: widget.animators,
        gameId: gameId,
        nameKey: nameKey,
        levelId: levelId,
        continueSaved: continueSaved,
        settings: widget.settings,
        howTo: widget.variants[gameId]?.howTo,
        showHowToFirst: !widget.settings.current.hasSeenHowTo(gameId),
        onHowToShown: () => unawaited(widget.settings.markHowToSeen(gameId)),
        onOpenSettings: _openSettings,
        best: _bestScoreOf(gameId),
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
        return game.headline;
      }
    }
    return 0;
  }

  Future<void> _openGame(GameSummary game) async {
    if (!game.hasLevels) {
      await _push(
        GameEntryScreen(
          gameId: game.gameId,
          home: widget.home,
          board:
              widget.variants[game.gameId]?.entryBoard ?? BoardView(const []),
          renderer: _rendererOf(game.gameId),
          howTo: widget.variants[game.gameId]?.howTo,
          settings: widget.settings,
          // Leaving the game goes home, so it takes the entry's place.
          onPlay: ({required continueSaved}) => unawaited(
            _openGameSession(
              gameId: game.gameId,
              nameKey: game.nameKey,
              continueSaved: continueSaved,
              replace: true,
            ),
          ),
        ),
      );
      await widget.home.load();
      return;
    }
    await _push(
      LevelSelectScreen(
        gameId: game.gameId,
        nameKey: game.nameKey,
        look:
            widget.variants[game.gameId]?.levelSelect ??
            (hintKey: '', bestKey: '', tile: const FlatLevelTileLook()),
        viewModel: widget.levelSelect,
        howTo: widget.variants[game.gameId]?.howTo,
        settings: widget.settings,
        onPlay: (level, {required continueSaved}) async {
          await _openGameSession(
            gameId: game.gameId,
            nameKey: game.nameKey,
            levelId: level.levelId,
            continueSaved: continueSaved,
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

  IBoardRenderer _rendererOf(String gameId) =>
      widget.renderers[gameId] ?? widget.renderer;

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
      // The screens without a top bar take the status bar from here, so it
      // follows the chosen theme on every screen.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: HexaBlockTheme.statusBar(Theme.of(context).brightness),
        child: StringsScope(
          strings: AppStrings(preferences.language),
          child: FeedbackScope(
            feedback: _feedback,
            child: child ?? const SizedBox(),
          ),
        ),
      ),
      home: _loading
          ? SplashScreen(
              ready: _ready,
              onSnap: () => _feedback.give(GameMoment.snap),
              onDone: () => setState(() => _loading = false),
            )
          : HomeScreen(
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
              previews: {
                for (final MapEntry(:key, :value) in widget.variants.entries)
                  key: value.preview,
              },
              renderers: {
                for (final gameId in widget.variants.keys)
                  gameId: _rendererOf(gameId),
              },
            ),
    );
  }
}
