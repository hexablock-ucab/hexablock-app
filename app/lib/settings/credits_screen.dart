import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../common/onix/onix_background.dart';
import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';

/// The credits and licenses (S20, mockup 23): the team, the sounds and the
/// music the app ships, the references its algorithms follow, and Flutter's
/// own page of open-source licenses. Its content mirrors
/// `THIRD_PARTY_NOTICES.md`; names are proper nouns and stay untranslated.
class CreditsScreen extends StatelessWidget {
  /// Creates the screen.
  const CreditsScreen({super.key});

  static const List<String> _team = [
    'Eduard Velasco',
    'Ali Dahouk',
    'Valentina Maza',
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget header(String key) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        strings.text(key).toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 0.6),
      ),
    );
    Widget badge(String text) =>
        Chip(label: Text(text), visualDensity: VisualDensity.compact);
    return OnixScaffold(
      key: ScreenKeys.credits,
      appBar: AppBar(title: Text(strings.text('creditsTitle'))),
      body: ListView(
        children: [
          header('creditsTeam'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final name in _team) Chip(label: Text(name))],
            ),
          ),
          header('creditsAssets'),
          ListTile(
            title: const Text('Geist'),
            subtitle: Text(strings.text('creditsGeistBody')),
            trailing: badge('OFL 1.1'),
          ),
          ListTile(
            title: const Text('Interface Sounds'),
            subtitle: Text(strings.text('creditsSoundsBody')),
            trailing: badge('CC0'),
          ),
          ListTile(
            title: Text(strings.text('creditsMusic')),
            subtitle: Text(strings.text('creditsMusicBody')),
            trailing: badge(strings.text('creditsOwn')),
          ),
          header('creditsReferences'),
          ListTile(
            title: const Text('Hexagonal Grids'),
            subtitle: Text(strings.text('creditsHexGridsBody')),
          ),
          ListTile(
            title: const Text('Mulberry32'),
            subtitle: Text(strings.text('creditsMulberryBody')),
            trailing: badge('CC0'),
          ),
          ListTile(
            key: ScreenKeys.openSourceLicenses,
            title: Text(strings.text('creditsOpenSource')),
            subtitle: Text(strings.text('creditsOpenSourceBody')),
            trailing: const Icon(Icons.chevron_right),
            onTap: context.tapped(() {
              registerAppLicenses();
              showLicensePage(
                context: context,
                applicationName: 'HexaBlock',
                applicationVersion: appVersion,
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            strings.text('creditsCourse'),
            textAlign: TextAlign.center,
            style: muted,
          ),
          Text(
            strings.text('versionLabel', {'version': appVersion}),
            key: ScreenKeys.appVersion,
            textAlign: TextAlign.center,
            style: muted,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
