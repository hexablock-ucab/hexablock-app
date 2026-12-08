import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import 'common/how_to_play.dart';
import 'game/level_select_screen.dart';
import 'game/preview_game.dart';
import 'game/preview_screen.dart';
import 'home/game_entry_screen.dart';
import 'home/home_screen.dart';
import 'l10n/app_strings.dart';
import 'settings/settings_screen.dart';
import 'theme/hexablock_theme.dart';

/// The root widget of HexaBlock Suite. It follows the preferences, so a new
/// language or theme applies to every screen at once (FR-10, FR-18).
class HexaBlockApp extends StatefulWidget {
  /// Creates the app with the view models the composition root wired.
  const HexaBlockApp({
    required this.settings,
    required this.home,
    this.previews = const {},
    this.howTo = const {},
    super.key,
  });

  /// How each game is played, by game id (FR-17).
  final Map<String, HowToPlay> howTo;

  /// The preferences.
  final SettingsViewModel settings;

  /// The game cards.
  final HomeViewModel home;

  /// The games the screen can already play, by game id (scaffolding until
  /// the game session of E2).
  final Map<String, PreviewLevels> previews;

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

  void _push(Widget screen) => unawaited(
    _navigator.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => screen),
    ),
  );

  /// Opens [level]; the next level replaces it, so Back returns to the
  /// level select.
  void _play(
    String nameKey,
    PreviewLevels levels,
    HowToPlay? howTo,
    int level, {
    bool replace = false,
  }) {
    final route = MaterialPageRoute<void>(
      builder: (_) => PreviewScreen(
        nameKey: nameKey,
        level: level,
        levelCount: levels.levelCount,
        open: levels.open,
        onNextLevel: (next) =>
            _play(nameKey, levels, howTo, next, replace: true),
        symbols: widget.settings.current.tileSymbols,
        howTo: howTo,
      ),
    );
    final navigator = _navigator.currentState;
    unawaited(
      replace ? navigator?.pushReplacement(route) : navigator?.push(route),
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
        onOpenSettings: () => _push(SettingsScreen(viewModel: widget.settings)),
        onOpenGame: (game) {
          final levels = widget.previews[game.gameId];
          if (levels == null) {
            _push(
              GameEntryScreen(
                nameKey: game.nameKey,
                howTo: widget.howTo[game.gameId],
              ),
            );
            return;
          }
          _push(
            LevelSelectScreen(
              nameKey: game.nameKey,
              hintKey: levels.hintKey,
              levelCount: levels.levelCount,
              howTo: widget.howTo[game.gameId],
              onPlay: (level) =>
                  _play(game.nameKey, levels, widget.howTo[game.gameId], level),
            ),
          );
        },
      ),
    );
  }
}
