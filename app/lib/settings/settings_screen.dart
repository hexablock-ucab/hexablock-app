import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/onix/onix_route.dart';
import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import 'credits_screen.dart';

/// The settings screen (FR-09, FR-10, FR-18, mockup 11): music, effects,
/// vibration, language, theme and symbols on the tiles. Every change applies at once.
/// The credits open from the last row (S20).
class SettingsScreen extends StatefulWidget {
  /// Creates the screen.
  const SettingsScreen({
    required this.viewModel,
    this.account,
    this.onOpenAccount,
    super.key,
  });

  /// The preferences shown and changed.
  final SettingsViewModel viewModel;

  /// Optional account view model to show sign-in and sync state (FR-11, FR-15).
  final AccountViewModel? account;

  /// Opens the account screen.
  final VoidCallback? onOpenAccount;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
    widget.account?.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_redraw);
    widget.account?.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final vm = widget.viewModel;
    final current = vm.current;
    final theme = Theme.of(context);
    Widget header(String key) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        strings.text(key).toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 0.6),
      ),
    );
    return OnixScaffold(
      key: ScreenKeys.settings,
      appBar: AppBar(
        title: Text(
          strings.text('settingsTitle'),
          key: ScreenKeys.settingsTitle,
        ),
      ),
      body: ListView(
        children: [
          if (widget.onOpenAccount != null) ...[
            header('settingsAccount'),
            ListTile(
              key: ScreenKeys.settingsAccountRow,
              leading: const Icon(Icons.sync),
              title: Text(
                widget.account?.account.isSignedIn ?? false
                    ? widget.account!.account.username
                    : strings.text('accountSignIn'),
              ),
              subtitle: Text(strings.text('settingsAccountBody')),
              trailing: Chip(
                label: Text(
                  !(widget.account?.account.isSignedIn ?? false)
                      ? strings.text('accountTitle')
                      : switch (widget.account!.syncStatus) {
                          SyncStatus.synced => strings.text(
                            'syncUpToDateShort',
                          ),
                          SyncStatus.pending => strings.text('syncFailed'),
                          SyncStatus.offline => strings.text('syncOffline'),
                        },
                ),
              ),
              onTap: context.tapped(widget.onOpenAccount),
            ),
          ],
          header('settingsSound'),
          SwitchListTile(
            key: ScreenKeys.musicSwitch,
            title: Text(strings.text('settingsMusic')),
            subtitle: Text(strings.text('settingsMusicBody')),
            value: current.musicOn,
            onChanged: context.switched(vm.changeMusic),
          ),
          SwitchListTile(
            key: ScreenKeys.effectsSwitch,
            title: Text(strings.text('settingsEffects')),
            subtitle: Text(strings.text('settingsEffectsBody')),
            value: current.effectsOn,
            onChanged: context.switched(vm.changeEffects),
          ),
          SwitchListTile(
            key: ScreenKeys.hapticsSwitch,
            title: Text(strings.text('settingsHaptics')),
            subtitle: Text(strings.text('settingsHapticsBody')),
            value: current.hapticsOn,
            onChanged: context.switched(vm.changeHaptics),
          ),
          header('settingsDisplay'),
          ListTile(title: Text(strings.text('settingsLanguage'))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<Language>(
              segments: [
                ButtonSegment(
                  value: Language.es,
                  label: Text('Español', key: ScreenKeys.language('es')),
                ),
                ButtonSegment(
                  value: Language.en,
                  label: Text('English', key: ScreenKeys.language('en')),
                ),
              ],
              selected: {current.language},
              onSelectionChanged: context.chosen(
                (picked) => vm.changeLanguage(picked.first),
              ),
            ),
          ),
          ListTile(title: Text(strings.text('settingsTheme'))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeChoice>(
              segments: [
                for (final (choice, key) in const [
                  (ThemeChoice.light, 'settingsThemeLight'),
                  (ThemeChoice.dark, 'settingsThemeDark'),
                  (ThemeChoice.system, 'settingsThemeSystem'),
                ])
                  ButtonSegment(
                    value: choice,
                    label: Text(
                      strings.text(key),
                      key: ScreenKeys.theme(choice.name),
                    ),
                  ),
              ],
              selected: {current.theme},
              onSelectionChanged: context.chosen(
                (picked) => vm.changeTheme(picked.first),
              ),
            ),
          ),
          SwitchListTile(
            key: ScreenKeys.symbolsSwitch,
            title: Text(strings.text('settingsGlyphs')),
            subtitle: Text(strings.text('settingsGlyphsBody')),
            value: current.tileSymbols,
            onChanged: context.switched(vm.changeTileSymbols),
          ),
          header('settingsAbout'),
          ListTile(
            key: ScreenKeys.creditsRow,
            title: Text(strings.text('settingsCredits')),
            subtitle: Text(strings.text('settingsCreditsBody')),
            trailing: const Icon(Icons.chevron_right),
            onTap: context.tapped(
              () => Navigator.of(context)
                  .push(OnixRoute<void>(builder: (_) => const CreditsScreen())),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
