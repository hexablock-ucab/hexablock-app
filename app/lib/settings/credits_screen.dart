import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../common/onix/hexa_logo.dart';
import '../common/onix/onix_background.dart';
import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_route.dart';
import '../common/onix/row_card.dart';
import '../common/onix/tile_token.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'licenses_screen.dart';

/// The credits and licenses (S20, spec §6.7): the team, the sounds and the
/// music the app ships, the references its algorithms follow and the
/// open-source licenses. Its content mirrors `THIRD_PARTY_NOTICES.md`; names
/// are proper nouns and stay untranslated.
class CreditsScreen extends StatelessWidget {
  /// Creates the screen.
  const CreditsScreen({super.key});

  static const List<(String, String, String)> _team = [
    ('Eduard Velasco', 'EV', 'tile-cyan'),
    ('Ali Dahouk', 'AD', 'tile-red'),
    ('Valentina Maza', 'VM', 'tile-green'),
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final note = OnixType.rowDetail.copyWith(color: muted);
    Widget badge(String text) => OnixChip(text, quiet: true);
    return OnixScaffold(
      key: ScreenKeys.credits,
      appBar: AppBar(title: Text(strings.text('creditsTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Center(child: HexaLogoMark()),
          const SizedBox(height: 8),
          Center(
            child: HexaWordmark(
              color: colors.color('text'),
              muted: muted,
              style: OnixType.brand,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            strings.text('creditsCourse'),
            textAlign: TextAlign.center,
            style: note,
          ),
          Text(
            strings.text('versionLabel', {'version': appVersion}),
            key: ScreenKeys.appVersion,
            textAlign: TextAlign.center,
            style: note,
          ),
          OnixGroupTitle(strings.text('creditsTeam')),
          OnixRowCard([
            for (final (name, initials, token) in _team)
              OnixRow(
                title: name,
                leading: TileToken(color: colors.color(token), label: initials),
              ),
          ]),
          OnixGroupTitle(strings.text('creditsAssets')),
          OnixRowCard([
            OnixRow(
              title: 'Geist',
              subtitle: strings.text('creditsGeistBody'),
              trailing: badge('OFL 1.1'),
            ),
            OnixRow(
              title: 'Interface Sounds',
              subtitle: strings.text('creditsSoundsBody'),
              trailing: badge('CC0'),
            ),
            OnixRow(
              title: strings.text('creditsMusic'),
              subtitle: strings.text('creditsMusicBody'),
              trailing: badge(strings.text('creditsOwn')),
            ),
          ]),
          OnixGroupTitle(strings.text('creditsReferences')),
          OnixRowCard([
            OnixRow(
              title: 'Hexagonal Grids',
              subtitle: strings.text('creditsHexGridsBody'),
            ),
            OnixRow(
              title: 'Mulberry32',
              subtitle: strings.text('creditsMulberryBody'),
              trailing: badge('CC0'),
            ),
            OnixRow(
              key: ScreenKeys.openSourceLicenses,
              title: strings.text('creditsOpenSource'),
              subtitle: strings.text('creditsOpenSourceBody'),
              onTap: () {
                registerAppLicenses();
                Navigator.of(
                  context,
                ).push(OnixRoute<void>(builder: (_) => const LicensesScreen()));
              },
            ),
          ]),
        ],
      ),
    );
  }
}
