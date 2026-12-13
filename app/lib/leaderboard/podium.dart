import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_icons.dart';
import '../l10n/app_strings.dart';
import '../rendering/onix/board_plate_painter.dart';
import '../rendering/onix/hex_geometry.dart';
import '../rendering/onix/onix_colors.dart';
import '../rendering/onix/onix_paint.dart';
import '../rendering/onix/sort_tile_painter.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';

/// What one place of the podium says: the player, the main figure (which may
/// hold ★) and the line under it.
typedef PodiumPlace = ({String name, String figure, String detail});

/// The podium (spec §6.7): stacks of 6, 4 and 2 tiles for the first three,
/// second to the left and third to the right, on three wells of the plate.
class Podium extends StatelessWidget {
  /// The podium of [places], from first to third; fewer leave wells empty.
  const Podium(this.places, {super.key});

  /// The places, best first.
  final List<PodiumPlace> places;

  // From left to right: second, first, third.
  static const List<int> _order = [1, 0, 2];

  static final Duration _entrance =
      OnixMotion.tileIn + OnixMotion.podiumStagger * 2;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        ExcludeSemantics(
          child: AspectRatio(
            aspectRatio: 358 / 152,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(places.length.clamp(0, 3)),
              tween: Tween(begin: still ? 1 : 0, end: 1),
              duration: _entrance,
              builder: (context, t, _) => CustomPaint(
                painter: _PodiumPainter(
                  (
                    plate: colors.color('plate'),
                    sideLeft: colors.color('plate-side-left'),
                    sideRight: colors.color('plate-side-right'),
                    well: colors.color('well'),
                  ),
                  [
                    const Color(0xFFC58520),
                    colors.color('tile-cyan'),
                    colors.color('tile-red'),
                  ],
                  places.length,
                  t,
                ),
              ),
            ),
          ),
        ),
        if (places.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final rank in _order)
                Expanded(
                  child: rank < places.length
                      ? _labels(context, rank)
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }

  Widget _labels(BuildContext context, int rank) {
    final colors = DesignColors.of(context);
    final text = colors.color('text');
    final muted = colors.color('text-muted');
    final place = places[rank];
    return Semantics(
      container: true,
      label: [
        AppStrings.of(context).text('podiumPlace', {'n': rank + 1}),
        place.name,
        place.figure,
        place.detail,
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        key: ScreenKeys.podiumPlace(rank + 1),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              place.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OnixType.podiumName.copyWith(color: text),
            ),
          ),
          Text.rich(
            starredText(place.figure, colors.color('star'), size: 18),
            maxLines: 1,
            style: OnixType.podiumFigure.copyWith(color: text),
          ),
          Text(
            place.detail,
            textAlign: TextAlign.center,
            style: OnixType.podiumDetail.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}

class _PodiumPainter extends CustomPainter {
  _PodiumPainter(this.plate, this.colors, this.filled, this.progress);

  final PlateColors plate;
  final List<Color> colors;
  final int filled;
  final double progress;

  static const double _radius = 43;
  static const List<int> _heights = [6, 4, 2];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 358);
    final centres = [
      for (var i = 0; i < 3; i++) Offset(179 + (i - 1) * 358 / 3, 106),
    ];
    BoardPlatePainter(
      plate,
      stacks: true,
    ).paint(canvas, centres, _radius, HexGeometry.sortSquash);
    const painter = SortTilePainter(_radius * .84);
    for (final (column, rank) in Podium._order.indexed) {
      if (rank >= filled) {
        continue;
      }
      // Third first, then second, then first.
      final start = OnixMotion.podiumStagger * (2 - rank);
      final at =
          (progress * Podium._entrance.inMicroseconds - start.inMicroseconds) /
          OnixMotion.tileIn.inMicroseconds;
      if (at <= 0) {
        continue;
      }
      final scale = OnixMotion.easeOutBack.transform(at.clamp(0, 1));
      final centre = centres[column];
      canvas
        ..save()
        ..translate(centre.dx, centre.dy)
        ..scale(scale)
        ..translate(-centre.dx, -centre.dy);
      final color = colors[rank];
      final tiles = _heights[rank];
      painter.paintShadow(canvas, centre);
      for (var i = 0; i < tiles; i++) {
        painter.paintTile(
          canvas,
          painter.tileCentre(centre, i),
          color,
          face: i == tiles - 1,
        );
      }
      final top = painter.tileCentre(centre, tiles - 1);
      OnixPaint.number(
        canvas,
        '${rank + 1}',
        top.dx,
        top.dy + _radius * .19,
        _radius * .52,
        OnixColors.ink(color),
        OnixColors.inkShadow(color),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PodiumPainter old) =>
      old.filled != filled || old.progress != progress;
}
