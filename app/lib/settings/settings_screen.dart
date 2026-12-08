import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import 'credits_screen.dart';

/// The settings screen (FR-09, FR-10, FR-18, mockup 11): music, effects,
/// language, theme and symbols on the tiles. Every change applies at once.
/// The credits open from the last row (S20).
class SettingsScreen extends StatefulWidget {
  /// Creates the screen.
  const SettingsScreen({required this.viewModel, super.key});

  /// The preferences shown and changed.
  final SettingsViewModel viewModel;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
    final vm = widget.viewModel;
    final current = vm.current;
    final theme = Theme.of(context);
    Widget header(String key) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        strings.text(key).toUpperCase(),
        style: theme.textTheme.labelLarge,
      ),
    );
    return Scaffold(
      key: ScreenKeys.settings,
      appBar: AppBar(
        title: Text(
          strings.text('settingsTitle'),
          key: ScreenKeys.settingsTitle,
        ),
      ),
      body: ListView(
        children: [
          header('settingsSound'),
          SwitchListTile(
            key: ScreenKeys.musicSwitch,
            title: Text(strings.text('settingsMusic')),
            subtitle: Text(strings.text('settingsMusicBody')),
            value: current.musicOn,
            onChanged: vm.changeMusic,
          ),
          SwitchListTile(
            key: ScreenKeys.effectsSwitch,
            title: Text(strings.text('settingsEffects')),
            subtitle: Text(strings.text('settingsEffectsBody')),
            value: current.effectsOn,
            onChanged: vm.changeEffects,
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
              onSelectionChanged: (picked) => vm.changeLanguage(picked.first),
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
              onSelectionChanged: (picked) => vm.changeTheme(picked.first),
            ),
          ),
          SwitchListTile(
            key: ScreenKeys.symbolsSwitch,
            title: Text(strings.text('settingsGlyphs')),
            subtitle: Text(strings.text('settingsGlyphsBody')),
            value: current.tileSymbols,
            onChanged: vm.changeTileSymbols,
          ),
          header('settingsAbout'),
          ListTile(
            key: ScreenKeys.creditsRow,
            title: Text(strings.text('settingsCredits')),
            subtitle: Text(strings.text('settingsCreditsBody')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CreditsScreen()),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
