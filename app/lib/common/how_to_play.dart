import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'onix/onix_buttons.dart';
import 'onix/onix_icons.dart';
import 'onix/onix_sheet.dart';
import 'touch_feedback.dart';

/// A section of how to play (spec §9.4): its heading, its text and, for a
/// text whose numbers come from the level, the text to show while a level
/// is played with the figure of the HUD ([StatLine.labelKey]) each of its
/// placeholders reads; an empty [levelTextKey] means the text never changes.
typedef HowToSection = ({
  String headingKey,
  String textKey,
  String levelTextKey,
  Map<String, String> levelFigures,
});

/// What the how-to-play sheet of one game says (FR-17, spec §6.5 and §9.4):
/// its name, its three sections and whether the sheet stops a clock.
typedef HowToPlay = ({
  String gameId,
  String nameKey,
  List<HowToSection> sections,
  bool stopsClock,
});

/// Shows how to play [howTo]; it knows no game, so every screen uses it.
/// With [settings] it offers the language picker; [figures] are those of
/// the level being played, if any.
Future<void> showHowToPlay(
  BuildContext context,
  HowToPlay howTo, {
  SettingsViewModel? settings,
  List<StatLine> figures = const [],
}) => showOnixSheet<void>(
  context,
  opaque: howTo.stopsClock,
  builder: (context) => _HowToPlaySheet(howTo, settings, figures),
);

class _HowToPlaySheet extends StatelessWidget {
  const _HowToPlaySheet(this.howTo, this.settings, this.figures);

  final HowToPlay howTo;
  final SettingsViewModel? settings;
  final List<StatLine> figures;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final heading = OnixType.label.copyWith(
      fontSize: 13,
      height: 1.45,
      fontWeight: FontWeight.w600,
      color: colors.color('text-muted'),
    );
    final text = OnixType.body.copyWith(color: colors.color('primary-deep'));
    return Column(
      key: ScreenKeys.howToPlay,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: OnixSheetHeading(
                '${strings.text('howToPlayTitle')} · '
                '${strings.text(howTo.nameKey)}',
              ),
            ),
            if (settings case final settings?) _LanguagePicker(settings),
          ],
        ),
        if (howTo.stopsClock)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OnixChip(
                strings.text('howToPlayClockPaused'),
                key: ScreenKeys.howToPlayClock,
              ),
            ),
          ),
        for (final section in howTo.sections) ...[
          const SizedBox(height: 14),
          Text(strings.text(section.headingKey), style: heading),
          const SizedBox(height: 2),
          Text(_textOf(section, strings), style: text),
        ],
        OnixSheetActions([
          [
            OnixButton(
              key: ScreenKeys.howToPlayGotIt,
              label: strings.text('howToPlayGotIt'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ]),
      ],
    );
  }

  // The level's text when every figure it needs is on screen.
  String _textOf(HowToSection section, AppStrings strings) {
    final values = <String, Object>{};
    for (final MapEntry(key: placeholder, value: labelKey)
        in section.levelFigures.entries) {
      for (final figure in figures) {
        if (figure.labelKey == labelKey) {
          final limit = figure.shape == FigureShape.goal
              ? figure.total
              : figure.noteArgs['n'];
          if (limit != null) {
            values[placeholder] = limit;
          }
        }
      }
    }
    return section.levelTextKey.isNotEmpty &&
            values.length == section.levelFigures.length
        ? strings.text(section.levelTextKey, values)
        : strings.text(section.textKey);
  }
}

/// ES and EN, two buttons of 48 in one frame (spec §6.5); the one in use has
/// a lighter background.
class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker(this.settings);

  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    return Semantics(
      label: strings.text('howToLanguage'),
      container: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          border: Border.all(color: colors.color('line-strong')),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final language in Language.values)
              _option(context, language, strings.language == language, colors),
          ],
        ),
      ),
    );
  }

  Widget _option(
    BuildContext context,
    Language language,
    bool active,
    DesignColors colors,
  ) => Semantics(
    button: true,
    selected: active,
    child: GestureDetector(
      key: ScreenKeys.howToLanguage(language.name),
      behavior: HitTestBehavior.opaque,
      onTap: context.tapped(() => settings.changeLanguage(language)),
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        color: active ? colors.color('line') : null,
        child: Text(
          language.name.toUpperCase(),
          style: OnixType.subtitle.copyWith(
            fontWeight: active ? FontWeight.w600 : null,
            color: colors.color(active ? 'text' : 'text-muted'),
          ),
        ),
      ),
    ),
  );
}

/// The app-bar button that opens how to play [howTo].
class HowToPlayButton extends StatelessWidget {
  /// A button for [howTo]; with [settings] the sheet offers the language.
  const HowToPlayButton(this.howTo, {this.settings, super.key});

  /// What the sheet says.
  final HowToPlay howTo;

  /// The preferences the language picker changes.
  final SettingsViewModel? settings;

  @override
  Widget build(BuildContext context) => IconButton(
    key: ScreenKeys.howToPlayButton,
    tooltip: AppStrings.of(context).text('howToPlayTitle'),
    onPressed: context.tapped(
      () => showHowToPlay(context, howTo, settings: settings),
    ),
    icon: const StrokeIcon(OnixIcons.help),
  );
}
