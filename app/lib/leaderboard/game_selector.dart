import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'game_miniature.dart';

/// The games of the ranking side by side, each with its miniature.
class GameSelector extends StatelessWidget {
  /// The selector of [games] with [selected] chosen.
  const GameSelector({
    required this.games,
    required this.miniatures,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// The registered games.
  final List<GameSummary> games;

  /// The miniature of each game id.
  final Map<String, IGameMiniature> miniatures;

  /// The chosen game id.
  final String selected;

  /// Called with another game.
  final ValueChanged<GameSummary> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [for (final game in games) Expanded(child: _box(context, game))],
  );

  Widget _box(BuildContext context, GameSummary game) {
    final colors = DesignColors.of(context);
    final on = game.gameId == selected;
    final name = AppStrings.of(context).text(game.nameKey);
    final press = context.tapped(on ? () {} : () => onSelected(game));
    final miniature = miniatures[game.gameId];
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: on,
      label: name,
      excludeSemantics: true,
      onTap: press,
      child: GestureDetector(
        key: ScreenKeys.leaderboardGameTab(game.gameId),
        behavior: HitTestBehavior.opaque,
        onTap: press,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? colors.color('line-strong') : Colors.transparent,
            ),
            color: on ? colors.color('field') : null,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
            child: Opacity(
              opacity: on ? 1 : .6,
              child: Column(
                spacing: 4,
                children: [
                  SizedBox(
                    width: 52,
                    height: 40,
                    child: miniature == null
                        ? null
                        : CustomPaint(painter: _MiniaturePainter(miniature)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      name,
                      style: OnixType.rowDetail.copyWith(
                        color: colors.color('text'),
                        fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniaturePainter extends CustomPainter {
  _MiniaturePainter(this.miniature);

  final IGameMiniature miniature;

  @override
  void paint(Canvas canvas, Size size) => miniature.paint(canvas);

  @override
  bool shouldRepaint(_MiniaturePainter old) => old.miniature != miniature;
}
