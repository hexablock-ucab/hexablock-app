import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/onix_route.dart';
import '../common/onix/row_card.dart';
import '../common/onix/segmented_selector.dart';
import '../common/onix/tile_token.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'credits_screen.dart';
import 'symbol_sample.dart';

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

  String _syncLabel(AppStrings strings) {
    final account = widget.account;
    if (!(account?.account.isSignedIn ?? false)) {
      return strings.text('accountTitle');
    }
    return switch (account!.syncStatus) {
      SyncStatus.synced => strings.text('syncUpToDateShort'),
      SyncStatus.pending => strings.text('syncFailed'),
      SyncStatus.offline => strings.text('syncOffline'),
    };
  }

  Widget _accountRow(AppStrings strings, DesignColors colors) {
    final account = widget.account;
    final signedIn = account?.account.isSignedIn ?? false;
    final muted = colors.color('text-muted');
    final name = signedIn
        ? account!.account.username
        : strings.text('accountSignIn');
    return OnixRow(
      key: ScreenKeys.settingsAccountRow,
      leading: TileToken(
        color: colors.color('tile-yellow'),
        label: signedIn && name.isNotEmpty
            ? name.characters.first.toUpperCase()
            : '',
        icon: signedIn ? const [] : OnixIcons.account,
        textShare: .8,
      ),
      title: name,
      subtitle: strings.text('settingsAccountBody'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (signedIn)
            StrokeIcon(
              account!.syncStatus == SyncStatus.synced
                  ? OnixIcons.syncOk
                  : OnixIcons.syncOff,
              size: 18,
              color: muted,
            ),
          Text(
            _syncLabel(strings),
            style: OnixType.rowDetail.copyWith(color: muted),
          ),
        ],
      ),
      onTap: widget.onOpenAccount,
    );
  }

  Widget _choice(String label, Widget selector) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 12, 0, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          label,
          style: OnixType.body.copyWith(
            color: DesignColors.of(context).color('text'),
          ),
        ),
        selector,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final vm = widget.viewModel;
    final current = vm.current;
    return OnixScaffold(
      key: ScreenKeys.settings,
      appBar: AppBar(
        title: Text(
          strings.text('settingsTitle'),
          key: ScreenKeys.settingsTitle,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (widget.onOpenAccount != null) ...[
            OnixGroupTitle(strings.text('settingsAccount')),
            OnixRowCard([_accountRow(strings, colors)]),
          ],
          OnixGroupTitle(strings.text('settingsSound')),
          OnixRowCard([
            OnixSwitchRow(
              key: ScreenKeys.musicSwitch,
              title: strings.text('settingsMusic'),
              subtitle: strings.text('settingsMusicBody'),
              value: current.musicOn,
              onChanged: vm.changeMusic,
            ),
            OnixSwitchRow(
              key: ScreenKeys.effectsSwitch,
              title: strings.text('settingsEffects'),
              subtitle: strings.text('settingsEffectsBody'),
              value: current.effectsOn,
              onChanged: vm.changeEffects,
            ),
            OnixSwitchRow(
              key: ScreenKeys.hapticsSwitch,
              title: strings.text('settingsHaptics'),
              subtitle: strings.text('settingsHapticsBody'),
              value: current.hapticsOn,
              onChanged: vm.changeHaptics,
            ),
          ]),
          OnixGroupTitle(strings.text('settingsDisplay')),
          OnixRowCard([
            _choice(
              strings.text('settingsLanguage'),
              SegmentedSelector<Language>(
                selected: current.language,
                onSelected: vm.changeLanguage,
                segments: [
                  for (final (language, label) in const [
                    (Language.es, 'Español'),
                    (Language.en, 'English'),
                  ])
                    (
                      value: language,
                      label: label,
                      icon: const [],
                      key: ScreenKeys.language(language.name),
                    ),
                ],
              ),
            ),
            _choice(
              strings.text('settingsTheme'),
              SegmentedSelector<ThemeChoice>(
                selected: current.theme,
                onSelected: vm.changeTheme,
                segments: [
                  for (final (choice, key, icon) in const [
                    (ThemeChoice.light, 'settingsThemeLight', OnixIcons.sun),
                    (ThemeChoice.dark, 'settingsThemeDark', OnixIcons.moon),
                    (
                      ThemeChoice.system,
                      'settingsThemeSystem',
                      OnixIcons.display,
                    ),
                  ])
                    (
                      value: choice,
                      label: strings.text(key),
                      icon: icon,
                      key: ScreenKeys.theme(choice.name),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                OnixSwitchRow(
                  key: ScreenKeys.symbolsSwitch,
                  title: strings.text('settingsGlyphs'),
                  subtitle: strings.text('settingsGlyphsBody'),
                  value: current.tileSymbols,
                  onChanged: vm.changeTileSymbols,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SymbolSample(symbols: current.tileSymbols),
                ),
              ],
            ),
          ]),
          OnixGroupTitle(strings.text('settingsAbout')),
          OnixRowCard([
            OnixRow(
              key: ScreenKeys.creditsRow,
              title: strings.text('settingsCredits'),
              subtitle: strings.text('settingsCreditsBody'),
              onTap: () => Navigator.of(context)
                  .push(OnixRoute<void>(builder: (_) => const CreditsScreen())),
            ),
          ]),
        ],
      ),
    );
  }
}
