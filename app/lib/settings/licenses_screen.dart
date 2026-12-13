import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../common/onix/onix_background.dart';
import '../common/onix/onix_route.dart';
import '../common/onix/row_card.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'license_groups.dart';

/// The open-source licenses (spec §6.7), read from Flutter's
/// [LicenseRegistry] like `showLicensePage`, with every entry and its text
/// unchanged, and titles in the language of the app (FR-10).
class LicensesScreen extends StatefulWidget {
  /// Creates the screen.
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final Future<LicenseGroups> _groups = LicenseRegistry.licenses
      .toList()
      .then(
        (entries) => LicenseGroups(
          entries,
          ownPackages: appLicensedPackages.keys.toSet(),
        ),
      );

  void _open(LicensedPackage package) =>
      Navigator.of(context)
          .push(OnixRoute<void>(builder: (_) => LicenseTextScreen(package)));

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    String count(int n) => n == 1
        ? strings.text('licensesOne')
        : strings.text('licensesMany', {'n': n});
    Widget row(LicensedPackage package) => OnixRow(
      key: ScreenKeys.license(package.name),
      title: package.name,
      subtitle:
          appLicensedPackages[package.name] ?? count(package.entries.length),
      onTap: () => _open(package),
    );
    return OnixScaffold(
      key: ScreenKeys.licenses,
      appBar: AppBar(title: Text(strings.text('licensesTitle'))),
      body: FutureBuilder<LicenseGroups>(
        future: _groups,
        builder: (context, snapshot) {
          final groups = snapshot.data;
          if (groups == null) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: OnixRowCard([
                OnixRow(title: ''),
                OnixRow(title: ''),
                OnixRow(title: ''),
              ]),
            );
          }
          // Built lazily: there are hundreds of packages.
          final sections = <Widget Function()>[
            if (groups.game.isNotEmpty) ...[
              () => OnixGroupTitle(strings.text('licensesGame')),
              () => OnixRowCard([for (final p in groups.game) row(p)]),
            ],
            () => OnixGroupTitle(strings.text('licensesPackages')),
            for (final package in groups.packages)
              () => OnixRowCard([row(package)]),
          ];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: sections.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: sections[i](),
            ),
          );
        },
      ),
    );
  }
}

/// The full text of the licenses of one package, in its own language.
class LicenseTextScreen extends StatelessWidget {
  /// The licenses of [package].
  const LicenseTextScreen(this.package, {super.key});

  /// The package and its entries.
  final LicensedPackage package;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final paragraphs = [
      for (final (i, entry) in package.entries.indexed) ...[
        if (i > 0) null,
        ...entry.paragraphs,
      ],
    ];
    return OnixScaffold(
      appBar: AppBar(title: Text(package.name)),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: paragraphs.length,
        itemBuilder: (context, i) {
          final paragraph = paragraphs[i];
          if (paragraph == null) {
            return Divider(height: 32, color: colors.color('line'));
          }
          final centred = paragraph.indent == LicenseParagraph.centeredIndent;
          return Padding(
            padding: EdgeInsets.only(
              top: 8,
              left: centred ? 0 : 16.0 * paragraph.indent,
            ),
            child: Text(
              paragraph.text,
              textAlign: centred ? TextAlign.center : TextAlign.start,
              style: OnixType.body.copyWith(color: colors.color('text')),
            ),
          );
        },
      ),
    );
  }
}
