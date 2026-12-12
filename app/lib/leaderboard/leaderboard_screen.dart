import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';

/// Public global and per-level leaderboard screen (FR-13, FR-22, RANK-1..3,
/// NFR-07, mockups 22 and 22b).
///
/// All paging, scope switching and error classification live in
/// [LeaderboardViewModel] (layer 3).
class LeaderboardScreen extends StatefulWidget {
  /// Creates the screen backed by [viewModel] and the registered [games].
  const LeaderboardScreen({
    required this.viewModel,
    required this.games,
    this.timedGameIds = const {},
    this.initialGameId,
    super.key,
  });

  /// Layer-3 view model driving leaderboard queries.
  final LeaderboardViewModel viewModel;

  /// Registered game variants shown as tabs (no hardcoded variant list).
  final List<GameSummary> games;

  /// Game ids whose per-level leaderboard displays elapsed time instead of
  /// score (configured by the composition root).
  final Set<String> timedGameIds;

  /// Optional initially selected game id; defaults to the first registered.
  final String? initialGameId;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
    if (widget.games.isNotEmpty) {
      final initial = widget.games.firstWhere(
        (g) => g.gameId == widget.initialGameId,
        orElse: () => widget.games.first,
      );
      unawaited(
        widget.viewModel.selectGame(
          initial.gameId,
          hasLevels: initial.hasLevels,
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

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final showTimeColumn = widget.timedGameIds.contains(vm.gameId);

    return OnixScaffold(
      key: ScreenKeys.leaderboard,
      appBar: AppBar(title: Text(strings.text('leaderboardTitle'))),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  for (final game in widget.games)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ScreenKeys.leaderboardGameTab(game.gameId),
                        label: Text(strings.text(game.nameKey)),
                        selected: vm.gameId == game.gameId,
                        onSelected: context.chosen(
                          (_) => unawaited(
                            vm.selectGame(
                              game.gameId,
                              hasLevels: game.hasLevels,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: vm.hasLevels
                  ? _buildLevelControls(strings, vm)
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        label: Text(strings.text('leaderboardRecordNote')),
                      ),
                    ),
            ),
            Expanded(
              child: _buildBody(context, strings, theme, vm, showTimeColumn),
            ),
            if (vm.myEntry case final mine?)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Card(
                  key: ScreenKeys.leaderboardMyRow,
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: _EntryRow(
                      entry: mine,
                      strings: strings,
                      hasLevels: vm.hasLevels,
                      byLevel: vm.byLevel,
                      showTime: showTimeColumn,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                strings.text('leaderboardOncePerPlayer'),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelControls(AppStrings strings, LeaderboardViewModel vm) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          if (vm.byLevel && vm.availableLevels.isNotEmpty)
            DropdownButton<String>(
              key: ScreenKeys.leaderboardLevelPicker,
              value: vm.availableLevels.any((l) => l.levelId == vm.levelId)
                  ? vm.levelId
                  : vm.availableLevels.first.levelId,
              items: [
                for (final level in vm.availableLevels)
                  DropdownMenuItem(
                    value: level.levelId,
                    child: Text(
                      strings.text('levelNumber', {'level': level.number}),
                    ),
                  ),
              ],
              onChanged: context.chosen((selected) {
                if (selected != null) {
                  unawaited(vm.selectLevel(selected));
                }
              }),
            ),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                label: Text(
                  strings.text('leaderboardByLevel'),
                  key: ScreenKeys.leaderboardByLevelTab,
                ),
              ),
              ButtonSegment(
                value: false,
                label: Text(
                  strings.text('leaderboardGlobal'),
                  key: ScreenKeys.leaderboardGlobalTab,
                ),
              ),
            ],
            selected: {vm.byLevel},
            onSelectionChanged: context.chosen(
              (picked) => unawaited(vm.setScope(byLevel: picked.first)),
            ),
          ),
        ],
      );

  Widget _buildBody(
    BuildContext context,
    AppStrings strings,
    ThemeData theme,
    LeaderboardViewModel vm,
    bool showTimeColumn,
  ) {
    if (vm.isLoading && vm.entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.isOffline) {
      return _buildNotice(
        key: ScreenKeys.leaderboardOfflineCard,
        icon: Icons.wifi_off,
        message: strings.text('leaderboardOffline'),
        actionLabel: strings.text('actionRetry'),
        onAction: () => unawaited(vm.retry()),
      );
    }
    if (vm.hasError) {
      return _buildNotice(
        icon: Icons.error_outline,
        message: strings.text('leaderboardError'),
        actionLabel: strings.text('actionRetry'),
        onAction: () => unawaited(vm.retry()),
      );
    }
    if (vm.entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            strings.text('leaderboardEmpty'),
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _HeaderRow(
                  strings: strings,
                  hasLevels: vm.hasLevels,
                  byLevel: vm.byLevel,
                  showTime: showTimeColumn,
                ),
                const Divider(),
                for (var i = 0; i < vm.entries.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: _EntryRow(
                      entry: vm.entries[i],
                      strings: strings,
                      hasLevels: vm.hasLevels,
                      byLevel: vm.byLevel,
                      showTime: showTimeColumn,
                    ),
                  ),
                  if (i < vm.entries.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ),
        if (vm.hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: context.tapped(
                  vm.isLoading ? null : () => unawaited(vm.loadNextPage()),
                ),
                child: Text(strings.text('leaderboardLoadMore')),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNotice({
    required IconData icon,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    Key? key,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        key: key,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: context.tapped(onAction),
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.strings,
    required this.hasLevels,
    required this.byLevel,
    required this.showTime,
  });

  final AppStrings strings;
  final bool hasLevels;
  final bool byLevel;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Row(
      children: [
        SizedBox(width: 32, child: Text('#', style: style)),
        Expanded(
          child: Text(
            strings.text('leaderboardPlayer').toUpperCase(),
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (!hasLevels) ...[
          SizedBox(
            width: 72,
            child: Text(
              strings.text('statScore').toUpperCase(),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 58,
            child: Text(
              strings.text('leaderboardDate').toUpperCase(),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
        ] else if (byLevel) ...[
          SizedBox(
            width: 48,
            child: Text('★', style: style, textAlign: TextAlign.center),
          ),
          SizedBox(
            width: 48,
            child: Text(
              strings.text('statMovesShort').toUpperCase(),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(
              strings.text(showTime ? 'statTime' : 'statScore').toUpperCase(),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
        ] else ...[
          SizedBox(
            width: 44,
            child: Text('★', style: style, textAlign: TextAlign.end),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(
              strings.text('leaderboardLevelsHeader').toUpperCase(),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: Text(
              strings.text('statMovesShort').toUpperCase(),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.strings,
    required this.hasLevels,
    required this.byLevel,
    required this.showTime,
  });

  final LeaderboardEntry entry;
  final AppStrings strings;
  final bool hasLevels;
  final bool byLevel;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = entry.isMine
        ? strings.text('leaderboardYou', {'name': entry.username})
        : entry.username;
    final nameStyle = entry.isMine
        ? theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.bodyMedium;

    final tabular = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: HexaBlockTheme.tabularFigures,
    );

    return Row(
      children: [
        SizedBox(
          width: 32,
          child: Text(
            '${entry.rank}',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: entry.rank <= 3 ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: HexaBlockTheme.tabularFigures,
            ),
          ),
        ),
        Expanded(
          child: Text(name, style: nameStyle, overflow: TextOverflow.ellipsis),
        ),
        if (!hasLevels) ...[
          SizedBox(
            width: 72,
            child: Text(
              '${entry.score}',
              style: tabular,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 58,
            child: Text(
              _formatShortDate(entry.achievedAt),
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFeatures: HexaBlockTheme.tabularFigures,
              ),
            ),
          ),
        ] else if (byLevel) ...[
          SizedBox(
            width: 48,
            child: Text(
              '${entry.stars}★',
              style: tabular,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '${entry.moves}',
              style: tabular,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(
              showTime ? _formatDuration(entry.seconds) : '${entry.score}',
              style: tabular,
              textAlign: TextAlign.end,
            ),
          ),
        ] else ...[
          SizedBox(
            width: 44,
            child: Text(
              '${entry.stars}',
              style: tabular,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(
              '${entry.levelsCompleted}',
              style: tabular,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: Text(
              '${entry.moves}',
              style: tabular,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ],
    );
  }

  static String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static String _formatShortDate(DateTime utc) {
    final month = utc.month.toString().padLeft(2, '0');
    final day = utc.day.toString().padLeft(2, '0');
    return '$day/$month';
  }
}
