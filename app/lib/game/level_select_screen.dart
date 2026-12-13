import 'dart:async';
import 'dart:math' as math;

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/onix/anchored_sheet.dart';
import '../common/onix/onix_background.dart';
import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/onix_number.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'level_board.dart';
import 'level_tile_look.dart';

/// What the level select of one game says and draws; the composition root
/// gives one per level game (C-31).
typedef LevelSelectLook = ({
  String hintKey,
  String bestKey,
  ILevelTileLook tile,
});

/// Starts [level], or resumes its saved game when [continueSaved].
typedef PlayLevel = void Function(
  LevelSummary level, {
  required bool continueSaved,
});

/// The levels of a level game as the cells of a board (spec §6.7, FR-02,
/// FR-04, LEVEL-1): a tap selects, and the sheet at the foot plays.
class LevelSelectScreen extends StatefulWidget {
  /// Creates the level selector for [gameId] backed by [viewModel].
  const LevelSelectScreen({
    required this.gameId,
    required this.nameKey,
    required this.look,
    required this.viewModel,
    required this.howTo,
    required this.onPlay,
    this.settings,
    super.key,
  });

  /// The id of the game whose levels are listed.
  final String gameId;

  /// How the game is played (FR-17).
  final HowToPlay? howTo;

  /// The translation key of the game's name.
  final String nameKey;

  /// How this game's levels are drawn and described.
  final LevelSelectLook look;

  /// The view model loading the levels and progress.
  final LevelSelectViewModel viewModel;

  /// Opens an unlocked level.
  final PlayLevel onPlay;

  /// The preferences, for the language picker of how to play.
  final SettingsViewModel? settings;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
    unawaited(widget.viewModel.load(widget.gameId));
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) {
      setState(() {});
    }
  }

  // A second tap on the selected level does what the main button does.
  void _tap(LevelSummary level) {
    final selected = widget.viewModel.selectedLevel;
    if (level.unlocked && selected?.number == level.number) {
      widget.onPlay(level, continueSaved: level.hasSavedGame);
      return;
    }
    widget.viewModel.select(level.number);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final levels = widget.viewModel.levels;
    final selected = widget.viewModel.selectedLevel;
    final muted = OnixType.subtitle.copyWith(color: colors.color('text-muted'));
    return OnixScaffold(
      key: ScreenKeys.levelSelect,
      appBar: AppBar(
        title: Row(
          spacing: 8,
          children: [
            Text(strings.text(widget.nameKey)),
            Flexible(
              child: Text(
                strings.text('actionLevels'),
                style: muted,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (widget.howTo case final howTo?)
            HowToPlayButton(howTo, settings: widget.settings),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(
                    child: _Total(
                      label: strings.text('levelSelectProgress'),
                      value: levels.isEmpty
                          ? null
                          : widget.viewModel.completedCount,
                      of: levels.length,
                      spoken: strings.text('levelSelectDone', {
                        'done': widget.viewModel.completedCount,
                        'total': levels.length,
                      }),
                      bar: true,
                    ),
                  ),
                  Expanded(
                    child: _Total(
                      label: strings.text('hudStars'),
                      value: levels.isEmpty
                          ? null
                          : widget.viewModel.earnedStars,
                      of: levels.length * 3,
                      spoken: strings.text('levelSelectStars', {
                        'earned': widget.viewModel.earnedStars,
                        'total': levels.length * 3,
                      }),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.look.hintKey.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(strings.text(widget.look.hintKey), style: muted),
              ),
            Expanded(
              child: levels.isEmpty
                  ? const SizedBox.shrink()
                  : LevelBoard(
                      levels: levels,
                      selected: selected?.number ?? 0,
                      look: widget.look.tile,
                      onTap: _tap,
                    ),
            ),
            AnchoredSheet(
              key: ScreenKeys.levelDock,
              content: selected?.number ?? 0,
              child: _LevelDetail(
                level: selected,
                bestKey: widget.look.bestKey,
                onPlay: widget.onPlay,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// A total of the header: completed levels or stars, out of [of].
class _Total extends StatelessWidget {
  const _Total({
    required this.label,
    required this.value,
    required this.of,
    required this.spoken,
    this.bar = false,
  });

  final String label;
  final int? value;
  final int of;
  final String spoken;
  final bool bar;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    return Semantics(
      label: '$label: $spoken',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: OnixType.label.copyWith(color: muted)),
          Text.rich(
            TextSpan(
              text: value == null ? '—' : '$value',
              style: OnixType.hudFigure.copyWith(color: colors.color('text')),
              children: [
                if (value != null)
                  TextSpan(
                    text: ' / $of',
                    style: OnixType.subtitle.copyWith(color: muted),
                  ),
              ],
            ),
          ),
          if (bar && of > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                spacing: of > 30 ? 1 : 3,
                children: [
                  for (var i = 0; i < of; i++)
                    Expanded(
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: colors.color(
                            i < (value ?? 0) ? 'secondary' : 'line-strong',
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// What the sheet says about the selected level, with its buttons.
class _LevelDetail extends StatelessWidget {
  const _LevelDetail({
    required this.level,
    required this.bestKey,
    required this.onPlay,
  });

  final LevelSummary? level;
  final String bestKey;
  final PlayLevel onPlay;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final level = this.level;
    final play = OnixButton(
      key: ScreenKeys.levelPlay,
      label: strings.text('actionPlay'),
      onPressed: level != null && level.unlocked
          ? () => onPlay(level, continueSaved: false)
          : null,
    );
    if (level == null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [play]);
    }
    final stars = level.hasBest ? level.best['stars'] ?? 0 : 0;
    final detail = !level.unlocked
        ? strings.text('levelLocked', {
            'level': level.number,
            'required': math.max(1, level.number - 1),
          })
        : level.hasBest
        ? strings.text(bestKey, {
            'moves': onixNumber(level.best['moves'] ?? 0),
            'score': onixNumber(level.best['score'] ?? 0),
            'time': onixTime(level.best['seconds'] ?? 0),
          })
        : strings.text('levelNoBest');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 8,
          children: [
            AnchoredSheetTitle(
              strings.text('levelNumber', {'level': level.number}),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: !level.unlocked
                    ? const SizedBox.shrink()
                    : level.hasSavedGame
                    ? OnixChip(strings.text('savedGameBadge'))
                    : level.hasBest
                    ? const SizedBox.shrink()
                    : OnixChip(strings.text('chipNew'), quiet: true),
              ),
            ),
            if (level.unlocked)
              Semantics(
                label: strings.text('starsOf', {'n': stars}),
                excludeSemantics: true,
                child: OnixStars(stars),
              )
            else
              StrokeIcon(OnixIcons.lock, size: 18, color: colors.color('text')),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 14),
          child: Text(
            detail,
            style: OnixType.subtitle.copyWith(
              color: colors.color('text-muted'),
              fontFeatures: OnixType.tabular,
            ),
          ),
        ),
        if (level.unlocked && level.hasSavedGame)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: OnixButton(
                  key: ScreenKeys.resumeNewGame,
                  label: strings.text('resumeNewGame'),
                  kind: OnixButtonKind.secondary,
                  onPressed: () => onPlay(level, continueSaved: false),
                ),
              ),
              Expanded(
                child: OnixButton(
                  key: ScreenKeys.resumeContinue,
                  label: strings.text('resumeContinue'),
                  onPressed: () => onPlay(level, continueSaved: true),
                ),
              ),
            ],
          )
        else
          play,
      ],
    );
  }
}
