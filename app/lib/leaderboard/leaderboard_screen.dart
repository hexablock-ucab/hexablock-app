import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/onix_number.dart';
import '../common/onix/onix_sheet.dart';
import '../common/onix/segmented_selector.dart';
import '../common/touch_feedback.dart';
import '../game/level_board.dart';
import '../game/level_tile_look.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'game_miniature.dart';
import 'game_selector.dart';
import 'podium.dart';
import 'ranking_table.dart';

/// Public global and per-level leaderboard screen (FR-13, FR-22, RANK-1..3,
/// NFR-07, spec §6.7).
///
/// All paging, scope switching and error classification live in
/// [LeaderboardViewModel] (layer 3).
class LeaderboardScreen extends StatefulWidget {
  /// Creates the screen backed by [viewModel] and the registered [games].
  const LeaderboardScreen({
    required this.viewModel,
    required this.games,
    this.miniatures = const {},
    this.levelTiles = const {},
    this.timedGameIds = const {},
    this.initialGameId,
    this.isSignedIn,
    this.onOpenAccount,
    super.key,
  });

  /// Layer-3 view model driving leaderboard queries.
  final LeaderboardViewModel viewModel;

  /// Registered game variants shown as tabs (no hardcoded variant list).
  final List<GameSummary> games;

  /// The miniature of each game in the selector.
  final Map<String, IGameMiniature> miniatures;

  /// How each level game draws its tiles in the level picker.
  final Map<String, ILevelTileLook> levelTiles;

  /// Game ids whose per-level leaderboard displays elapsed time instead of
  /// score (configured by the composition root).
  final Set<String> timedGameIds;

  /// Optional initially selected game id; defaults to the first registered.
  final String? initialGameId;

  /// Whether the player has a signed-in account; asked at each build.
  final bool Function()? isSignedIn;

  /// Opens the account, and ends when the player comes back; null where the
  /// game has no accounts.
  final Future<void> Function()? onOpenAccount;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
    if (widget.games.isNotEmpty) {
      _select(
        widget.games.firstWhere(
          (g) => g.gameId == widget.initialGameId,
          orElse: () => widget.games.first,
        ),
      );
    }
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

  void _select(GameSummary game) => unawaited(
    widget.viewModel.selectGame(game.gameId, hasLevels: game.hasLevels),
  );

  // What the player did in the account changes the invitation and whose row is
  // marked as theirs.
  Future<void> _openAccount(Future<void> Function() open) async {
    await open();
    if (mounted) {
      setState(() {});
      await widget.viewModel.retry();
    }
  }

  LevelSummary? get _level {
    final vm = widget.viewModel;
    for (final level in vm.availableLevels) {
      if (level.levelId == vm.levelId) {
        return level;
      }
    }
    return vm.availableLevels.firstOrNull;
  }

  Future<void> _pickLevel() async {
    final vm = widget.viewModel;
    final look = widget.levelTiles[vm.gameId];
    if (look == null) {
      return;
    }
    final strings = AppStrings.of(context);
    final name = widget.games
        .where((g) => g.gameId == vm.gameId)
        .map((g) => strings.text(g.nameKey))
        .join();
    final picked = await showOnixSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnixSheetHeading(strings.text('actionLevels'), lead: name),
          SizedBox(
            height: 340,
            child: LevelBoard(
              levels: vm.availableLevels,
              selected: _level?.number ?? 1,
              look: look,
              refusesLocked: false,
              onTap: (level) => Navigator.of(sheet).pop(level.levelId),
            ),
          ),
        ],
      ),
    );
    if (picked != null) {
      await vm.selectLevel(picked);
    }
  }

  List<RankingColumn> _columns(AppStrings strings) {
    final vm = widget.viewModel;
    RankingColumn column(
      String header,
      double width,
      String Function(LeaderboardEntry) value, {
      String? spoken,
    }) =>
        (header: header, spoken: spoken ?? header, width: width, value: value);
    final stars = column(
      '★',
      34,
      (e) => '${e.stars}',
      spoken: strings.text('hudStars'),
    );
    final moves = column(
      strings.text('statMovesShort'),
      52,
      (e) => '${e.moves}',
    );
    if (!vm.hasLevels) {
      return [
        column(strings.text('statScore'), 76, (e) => onixNumber(e.score)),
        column(
          strings.text('leaderboardDate'),
          56,
          (e) => _shortDate(e.achievedAt),
        ),
      ];
    }
    if (!vm.byLevel) {
      return [
        stars,
        column(
          strings.text('leaderboardLevelsHeader'),
          62,
          (e) => '${e.levelsCompleted}',
        ),
        moves,
      ];
    }
    final timed = widget.timedGameIds.contains(vm.gameId);
    return [
      stars,
      moves,
      column(
        strings.text(timed ? 'statTime' : 'statScore'),
        64,
        (e) => timed ? onixTime(e.seconds) : onixNumber(e.score),
      ),
    ];
  }

  PodiumPlace _place(AppStrings strings, LeaderboardEntry entry) {
    final vm = widget.viewModel;
    final name = entry.isMine
        ? strings.text('leaderboardYou', {'name': entry.username})
        : entry.username;
    if (!vm.hasLevels) {
      return (
        name: name,
        figure: onixNumber(entry.score),
        detail: _shortDate(entry.achievedAt),
      );
    }
    final moves =
        '${entry.moves} ${strings.text('statMovesShort').toLowerCase()}';
    if (vm.byLevel) {
      final last = widget.timedGameIds.contains(vm.gameId)
          ? onixTime(entry.seconds)
          : onixNumber(entry.score);
      return (name: name, figure: '★' * entry.stars, detail: '$moves · $last');
    }
    final levels = strings.text('leaderboardLevelsHeader').toLowerCase();
    return (
      name: name,
      figure: '${entry.stars} ★',
      detail: '${entry.levelsCompleted} $levels\n$moves',
    );
  }

  static String _clockTime(DateTime local) =>
      '${'${local.hour}'.padLeft(2, '0')}:${'${local.minute}'.padLeft(2, '0')}';

  static String _shortDate(DateTime utc) =>
      '${'${utc.day}'.padLeft(2, '0')}/${'${utc.month}'.padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final vm = widget.viewModel;
    final note = OnixType.rowDetail.copyWith(color: colors.color('text-muted'));
    final columns = _columns(strings);

    return OnixScaffold(
      key: ScreenKeys.leaderboard,
      appBar: AppBar(title: Text(strings.text('leaderboardTitle'))),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: GameSelector(
                games: widget.games,
                miniatures: widget.miniatures,
                selected: vm.gameId,
                onSelected: _select,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: vm.hasLevels
                  ? _levelControls(strings)
                  : Text(
                      strings.text('leaderboardRecordNote'),
                      textAlign: TextAlign.center,
                      style: note,
                    ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  if (vm.isStale)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          strings.text('leaderboardStale', {
                            'time': _clockTime(vm.loadedAt.toLocal()),
                          }),
                          key: ScreenKeys.leaderboardStaleNote,
                          textAlign: TextAlign.center,
                          style: note,
                        ),
                      ),
                    ),
                  ..._body(strings, columns),
                  const SizedBox(height: 16),
                  Text(
                    strings.text('leaderboardOncePerPlayer'),
                    textAlign: TextAlign.center,
                    style: note,
                  ),
                ],
              ),
            ),
            if (vm.myEntry case final mine?)
              MyRankingRow(
                key: ScreenKeys.leaderboardMyRow,
                entry: mine,
                columns: columns,
              ),
            // A guest has no row of their own: its place invites them in.
            if (widget.onOpenAccount case final open?
                when !(widget.isSignedIn?.call() ?? false))
              Padding(
                key: ScreenKeys.leaderboardSignInNote,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        strings.text('leaderboardSignInPrompt'),
                        style: note,
                      ),
                    ),
                    OnixButton(
                      key: ScreenKeys.leaderboardSignInButton,
                      expand: false,
                      label: strings.text('accountSignIn'),
                      kind: OnixButtonKind.secondary,
                      onPressed: () => unawaited(_openAccount(open)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _levelControls(AppStrings strings) {
    final vm = widget.viewModel;
    final level = _level;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: SegmentedSelector<bool>(
            selected: vm.byLevel,
            onSelected: (byLevel) =>
                unawaited(vm.selectScope(byLevel: byLevel)),
            segments: [
              (
                value: true,
                label: strings.text('leaderboardByLevel'),
                icon: const [],
                key: ScreenKeys.leaderboardByLevelTab,
              ),
              (
                value: false,
                label: strings.text('leaderboardGlobal'),
                icon: const [],
                key: ScreenKeys.leaderboardGlobalTab,
              ),
            ],
          ),
        ),
        if (vm.byLevel && level != null)
          _LevelChip(
            strings.text('levelNumber', {'level': level.number}),
            onTap: () => unawaited(_pickLevel()),
          ),
      ],
    );
  }

  List<Widget> _body(AppStrings strings, List<RankingColumn> columns) {
    final vm = widget.viewModel;
    final entries = vm.entries;
    if (vm.isLoading && entries.isEmpty) {
      return const [Podium([]), SizedBox(height: 14), RankingSkeleton()];
    }
    if (vm.isOffline) {
      return [
        const Podium([]),
        _notice(
          key: ScreenKeys.leaderboardOfflineCard,
          icon: OnixIcons.syncOff,
          message: strings.text('leaderboardOffline'),
        ),
      ];
    }
    if (vm.hasError) {
      return [
        const Podium([]),
        _notice(
          icon: OnixIcons.syncOff,
          message: strings.text('leaderboardError'),
        ),
      ];
    }
    if (entries.isEmpty) {
      return [
        const Podium([]),
        _notice(message: strings.text('leaderboardEmpty')),
      ];
    }
    return [
      Podium([for (final entry in entries.take(3)) _place(strings, entry)]),
      if (entries.length > 3) ...[
        const SizedBox(height: 14),
        RankingTable(entries: entries.sublist(3), columns: columns),
      ],
      if (vm.hasMore) ...[
        const SizedBox(height: 12),
        OnixButton(
          key: ScreenKeys.leaderboardLoadMore,
          label: strings.text('leaderboardLoadMore'),
          kind: OnixButtonKind.secondary,
          onPressed: vm.isLoading ? null : () => unawaited(vm.loadNextPage()),
        ),
      ],
    ];
  }

  // A message under the empty podium; with an icon it can be retried.
  Widget _notice({required String message, List<String>? icon, Key? key}) {
    final colors = DesignColors.of(context);
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Semantics(
        liveRegion: true,
        child: Column(
          spacing: 14,
          children: [
            if (icon != null)
              StrokeIcon(icon, size: 24, color: colors.color('text-muted')),
            Text(
              message,
              textAlign: TextAlign.center,
              style: OnixType.body.copyWith(color: colors.color('text')),
            ),
            if (icon != null)
              OnixButton(
                key: ScreenKeys.leaderboardRetry,
                label: AppStrings.of(context).text('actionRetry'),
                kind: OnixButtonKind.secondary,
                expand: false,
                onPressed: () => unawaited(widget.viewModel.retry()),
              ),
          ],
        ),
      ),
    );
  }
}

// The button that names the level and opens the board to pick another.
class _LevelChip extends StatelessWidget {
  const _LevelChip(this.label, {required this.onTap})
    : super(key: ScreenKeys.leaderboardLevelPicker);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final press = context.tapped(onTap);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: press,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: press,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.color('fill'),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.color('line')),
          ),
          child: Row(
            spacing: 6,
            children: [
              Text(
                label,
                style: OnixType.segment.copyWith(
                  color: colors.color('text'),
                  fontWeight: FontWeight.w600,
                ),
              ),
              RotatedBox(
                quarterTurns: 1,
                child: StrokeIcon(
                  OnixIcons.forward,
                  size: 16,
                  color: colors.color('text-muted'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
