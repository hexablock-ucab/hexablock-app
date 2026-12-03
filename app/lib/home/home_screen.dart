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
    super.key,
  });

  /// The game cards.
  final HomeViewModel viewModel;

  /// Opens the settings.
  final VoidCallback onOpenSettings;

  /// Opens the game of a card.
  final void Function(GameSummary game) onOpenGame;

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
                            child: Text(
                              strings.text(game.nameKey),
                              style: theme.textTheme.titleLarge,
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
}
