import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_icons.dart';
import '../common/onix/row_card.dart';
import '../common/onix/tile_token.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';

/// One column of the ranking: its header, how a screen reader names it, its
/// width and what a row says.
typedef RankingColumn = ({
  String header,
  String spoken,
  double width,
  String Function(LeaderboardEntry entry) value,
});

String _name(AppStrings strings, LeaderboardEntry entry) => entry.isMine
    ? strings.text('leaderboardYou', {'name': entry.username})
    : entry.username;

/// The rows of the players under the podium.
class RankingTable extends StatelessWidget {
  /// The table of [entries] with [columns].
  const RankingTable({required this.entries, required this.columns, super.key});

  /// The players, best first.
  final List<LeaderboardEntry> entries;

  /// What each row says after the name.
  final List<RankingColumn> columns;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final header = OnixType.tableHeader.copyWith(color: muted);
    final cell = OnixType.tableCell.copyWith(color: colors.color('text'));
    return OnixRowCard(key: ScreenKeys.leaderboardTable, [
      _Row(
        rank: '#',
        name: strings.text('leaderboardPlayer'),
        values: [for (final column in columns) column.header],
        columns: columns,
        style: header,
        rankStyle: header,
        height: 40,
      ),
      for (final entry in entries)
        _Row(
          key: ScreenKeys.leaderboardRow(entry.rank),
          rank: '${entry.rank}',
          name: _name(strings, entry),
          values: [for (final column in columns) column.value(entry)],
          columns: columns,
          style: entry.isMine
              ? cell.copyWith(fontWeight: FontWeight.w600)
              : cell,
          rankStyle: entry.isMine ? cell : cell.copyWith(color: muted),
          height: 48,
          spoken: [
            '${entry.rank}',
            _name(strings, entry),
            for (final column in columns)
              '${column.spoken}: ${column.value(entry)}',
          ].join(', '),
        ),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.rank,
    required this.name,
    required this.values,
    required this.columns,
    required this.style,
    required this.rankStyle,
    required this.height,
    this.spoken,
    super.key,
  });

  final String rank;
  final String name;
  final List<String> values;
  final List<RankingColumn> columns;
  final TextStyle style;
  final TextStyle rankStyle;
  final double height;
  final String? spoken;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: spoken,
    excludeSemantics: spoken != null,
    child: SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(width: 34, child: Text(rank, style: rankStyle)),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          for (final (i, value) in values.indexed)
            SizedBox(
              width: columns[i].width,
              child: Text.rich(
                starredText(value, style.color!),
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.end,
                style: style,
              ),
            ),
        ],
      ),
    ),
  );
}

/// The player's own row, anchored at the foot of the ranking.
class MyRankingRow extends StatelessWidget {
  /// The row of [entry] with [columns].
  const MyRankingRow({required this.entry, required this.columns, super.key});

  /// The player's entry.
  final LeaderboardEntry entry;

  /// What the row says after the name.
  final List<RankingColumn> columns;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final text = colors.color('text');
    final muted = colors.color('text-muted');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: MergeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.color('surface-2'), colors.color('sheet-bottom')],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: colors.color('line-strong')),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
            child: Row(
              spacing: 12,
              children: [
                TileToken(
                  color: colors.color('tile-yellow'),
                  label: '${entry.rank}',
                  size: 44,
                  textShare: .72,
                ),
                Expanded(
                  child: Text(
                    _name(strings, entry),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OnixType.tableCell.copyWith(
                      color: text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                for (final column in columns)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text.rich(
                        starredText(column.header, muted),
                        style: OnixType.podiumDetail.copyWith(color: muted),
                      ),
                      Text(
                        column.value(entry),
                        style: OnixType.tableCell.copyWith(
                          color: text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The rows of a ranking that is still on its way.
class RankingSkeleton extends StatelessWidget {
  /// The placeholder rows.
  const RankingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = DesignColors.of(context).color('line-strong');
    Widget bar(double width) => Container(
      width: width,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return ExcludeSemantics(
      child: OnixRowCard([
        for (final width in [92.0, 120.0, 78.0, 104.0, 88.0])
          SizedBox(
            height: 48,
            child: Row(
              spacing: 16,
              children: [bar(14), bar(width), const Spacer(), bar(46)],
            ),
          ),
      ]),
    );
  }
}
