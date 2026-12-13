import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/onix/anchored_sheet.dart';
import '../common/onix/onix_background.dart';
import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_number.dart';
import '../l10n/app_strings.dart';
import '../rendering/board_renderer.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'entry_board.dart';

/// Opens a game without levels, or resumes its saved game when
/// [continueSaved].
typedef EnterGame = void Function({required bool continueSaved});

/// The entry of a game without levels (spec §6.7): the record, a sample board
/// and what the player can do, with how to play in the bar (FR-16, FR-17).
class GameEntryScreen extends StatefulWidget {
  /// The entry of [gameId], read from [home].
  const GameEntryScreen({
    required this.gameId,
    required this.home,
    required this.board,
    required this.renderer,
    required this.onPlay,
    this.howTo,
    this.settings,
    super.key,
  });

  /// The game.
  final String gameId;

  /// The games with their records and saved games.
  final HomeViewModel home;

  /// The sample board.
  final BoardView board;

  /// Draws it.
  final IBoardRenderer renderer;

  /// Starts or resumes the game.
  final EnterGame onPlay;

  /// How the game is played (FR-17).
  final HowToPlay? howTo;

  /// The preferences, for the language picker of how to play.
  final SettingsViewModel? settings;

  @override
  State<GameEntryScreen> createState() => _GameEntryScreenState();
}

class _GameEntryScreenState extends State<GameEntryScreen> {
  @override
  void initState() {
    super.initState();
    widget.home.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.home.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final game = widget.home.games.firstWhere((g) => g.gameId == widget.gameId);
    final record = game.hasBest ? game.headline : null;
    final muted = colors.color('text-muted');
    return OnixScaffold(
      key: ScreenKeys.gameEntry,
      appBar: AppBar(
        title: Row(
          spacing: 8,
          children: [
            Text(strings.text(game.nameKey)),
            Flexible(
              child: Text(
                strings.text('hudFreePlay'),
                style: OnixType.subtitle.copyWith(color: muted),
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
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
              child: Column(
                children: [
                  Text(
                    strings.text('hudBest'),
                    style: OnixType.label.copyWith(color: muted),
                  ),
                  Text(
                    record == null || record == 0
                        ? strings.text('noValue')
                        : onixNumber(record),
                    style: OnixType.resultPoints.copyWith(
                      color: colors.color('text'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strings.text(game.rulesKey),
                    textAlign: TextAlign.center,
                    style: OnixType.body.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: EntryBoard(board: widget.board, renderer: widget.renderer),
            ),
            AnchoredSheet(
              content: game.hasSavedGame,
              child: game.hasSavedGame
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnchoredSheetTitle(strings.text('resumeTitle')),
                        Padding(
                          padding: const EdgeInsets.only(top: 2, bottom: 14),
                          child: Text(
                            strings.text('resumeBody', {
                              'game': strings.text(game.nameKey),
                            }),
                            style: OnixType.subtitle.copyWith(color: muted),
                          ),
                        ),
                        Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: OnixButton(
                                key: ScreenKeys.resumeNewGame,
                                label: strings.text('resumeNewGame'),
                                kind: OnixButtonKind.secondary,
                                onPressed: () =>
                                    widget.onPlay(continueSaved: false),
                              ),
                            ),
                            Expanded(
                              child: OnixButton(
                                key: ScreenKeys.resumeContinue,
                                label: strings.text('resumeContinue'),
                                onPressed: () =>
                                    widget.onPlay(continueSaved: true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : OnixButton(
                      key: ScreenKeys.entryPlay,
                      label: strings.text('actionPlay'),
                      onPressed: () => widget.onPlay(continueSaved: false),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
