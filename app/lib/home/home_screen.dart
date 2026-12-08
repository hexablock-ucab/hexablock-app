import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';

/// The home screen (FR-01, mockup 01): the suite name, the settings button
/// and one card per registered game. It names no game: the cards come from
/// [HomeViewModel].
class HomeScreen extends StatefulWidget {
  /// Creates the screen.
  const HomeScreen({
    required this.viewModel,
    required this.onOpenSettings,
    required this.onOpenGame,
    this.onContinue,
    super.key,
  });

  /// The game cards.
  final HomeViewModel viewModel;

  /// Opens the settings.
  final VoidCallback onOpenSettings;

  /// Opens the game of a card.
  final void Function(GameSummary game) onOpenGame;

  /// Continues the last game played (FR-19).
  final VoidCallback? onContinue;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      key: ScreenKeys.home,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.text('appTitle'),
                        style: theme.textTheme.headlineMedium,
                      ),
                      Text(
                        strings.text('homeSuite'),
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: ScreenKeys.settingsButton,
                  tooltip: strings.text('actionSettings'),
                  onPressed: widget.onOpenSettings,
                  icon: const Icon(Icons.settings),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (widget.viewModel.lastPlayed case final last?
                when widget.onContinue != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  key: ScreenKeys.continueCard,
                  color: theme.colorScheme.primaryContainer,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onContinue,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.play_arrow,
                            color: colors.gameColor(last.gameId),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.text('homeContinue'),
                                  style: theme.textTheme.labelLarge,
                                ),
                                Text(
                                  strings.text(last.nameKey),
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            for (final game in widget.viewModel.games)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  key: ScreenKeys.gameCard(game.gameId),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => widget.onOpenGame(game),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 72),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 72,
                            color: colors.gameColor(game.gameId),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    strings.text(game.nameKey),
                                    style: theme.textTheme.titleLarge,
                                  ),
                                  if (game.hasSavedGame) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      key: ScreenKeys.savedGameBadge(
                                        game.gameId,
                                      ),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.bookmark,
                                          size: 16,
                                          color: colors.gameColor(game.gameId),
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            _savedLabel(strings, game),
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.primary,
                                                ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _savedLabel(AppStrings strings, GameSummary game) {
    if (game.savedLevelId.isNotEmpty) {
      final level = int.tryParse(game.savedLevelId.split('-').last);
      if (level != null) {
        return strings.text('savedGameLevelBadge', {'level': level});
      }
    }
    return strings.text('savedGameBadge');
  }
}
