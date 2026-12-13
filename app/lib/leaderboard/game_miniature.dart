import 'package:material_ui/material_ui.dart';

import '../rendering/onix/line_tile_painter.dart';
import '../rendering/onix/onix_colors.dart';
import '../rendering/onix/onix_paint.dart';
import '../rendering/onix/sort_tile_painter.dart';
import '../theme/design_tokens.g.dart';

/// The small drawing that stands for one game in the ranking selector (spec
/// §6.7), on a grid of 52 × 40. The composition root gives one per game.
abstract interface class IGameMiniature {
  /// Draws the miniature.
  void paint(Canvas canvas);
}

Color _token(String name) => Color(designColorsByTheme['dark']![name] ?? 0);

/// Three tiles in a line, Hexa Lines.
class RowMiniature implements IGameMiniature {
  /// The miniature.
  const RowMiniature();

  @override
  void paint(Canvas canvas) {
    const painter = LineTilePainter(8.8);
    for (final (i, name) in [
      'tile-orange',
      'tile-cyan',
      'tile-green',
    ].indexed) {
      painter.paint(canvas, Offset(26 + (i - 1) * 15.6, 22), _token(name));
    }
  }
}

/// One green piece, Hexa Fit.
class PieceMiniature implements IGameMiniature {
  /// The miniature.
  const PieceMiniature();

  @override
  void paint(Canvas canvas) {
    const painter = LineTilePainter(8.8);
    for (final at in const [
      Offset(14.6, 15),
      Offset(30.2, 15),
      Offset(22.4, 27),
      Offset(38, 27),
    ]) {
      painter.paint(canvas, at, _token('tile-green'));
    }
  }
}

/// A stack, Hexa Sort.
class PileMiniature implements IGameMiniature {
  /// The miniature.
  const PileMiniature();

  @override
  void paint(Canvas canvas) {
    const painter = SortTilePainter(13.5);
    const at = Offset(26, 30);
    painter.paintShadow(canvas, at);
    for (var i = 0; i < 5; i++) {
      painter.paintTile(
        canvas,
        painter.tileCentre(at, i),
        _token('tile-violet'),
        face: i == 4,
      );
    }
  }
}

/// The 2048 tile, the goal of Hexa Merge (MERGE-1): its color, without the
/// ring and with the number larger so that it reads at this size.
class GoalMiniature implements IGameMiniature {
  /// The miniature.
  const GoalMiniature();

  static const int _goal = 2048;
  static const double _radius = 19.5;

  @override
  void paint(Canvas canvas) {
    final colors = OnixColors.fromTokens(designColorsByTheme['dark']!);
    final color = colors.mergeTile(_goal).color;
    const painter = SortTilePainter(_radius, squash: .9);
    const at = Offset(26, 23);
    painter.paintShadow(canvas, at);
    painter.paintTile(canvas, painter.tileCentre(at, 0), color);
    const size = _radius * .54;
    OnixPaint.number(
      canvas,
      OnixColors.mergeLabel(_goal),
      at.dx,
      painter.tileCentre(at, 0).dy + size * .36,
      size,
      OnixColors.ink(color),
      OnixColors.inkShadow(color),
    );
  }
}
