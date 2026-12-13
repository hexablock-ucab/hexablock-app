import 'dart:math' as math;
import 'dart:ui';

/// The look of one Hexa Merge value (specification §3.2).
typedef MergeTile = ({Color color, int lap, double numberSize});

/// The colors the Ónix tiles derive from their base color (specification
/// §3): highlight, sides, outline, ink and its engraving, the Sort symbol and
/// the Merge cycle.
///
/// Pure: every formula works in HSL like the prototype `ronda-2.html`
/// (`shade`, `hl`, `tone3`, `inkFor`, `ratio`, `mInfo`), with the same
/// rounding, so the derived colors are the ones of tables 3.1 and 3.2.
class OnixColors {
  /// The derivations for the tile colors of [tokens] (the `tile-*` and
  /// `merge-*` tokens of one theme).
  OnixColors.fromTokens(Map<String, int> tokens)
    : _mergeCycle = [
        for (final name in _mergeCycleTokens) Color(tokens[name] ?? 0),
      ],
      _bright = [
        for (var value = 128; value <= 16384; value *= 2)
          Color(tokens['merge-$value'] ?? 0),
      ];

  final List<Color> _mergeCycle;
  final List<Color> _bright;

  /// The order of the Merge cycle: Hueso, Cobalto, Ocre, Abeto, Granate,
  /// Ciruela.
  static const List<String> _mergeCycleTokens = [
    'tile-yellow',
    'tile-cyan',
    'tile-orange',
    'tile-green',
    'tile-red',
    'tile-violet',
  ];

  /// The number size per digit count, as a factor of the tile radius.
  static const List<double> _numberSizes = [
    0,
    0.62,
    0.6,
    0.5,
    0.41,
    0.34,
    0.29,
    0.25,
  ];

  /// The face of a tile of a lost game (spec §7.6).
  static const Color spentFace = Color(0xFF25272B);

  /// The number on a tile of a lost game.
  static const Color spentInk = Color(0xFF5A5D64);

  /// The reason of a loss, over the shadow on the board.
  static const Color defeatReason = Color(0xFFCFCCC5);

  /// Ivory: the ink of dark tiles.
  static const Color ivory = Color(0xFFF3EEE4);

  /// Gold: the streak under a combo label and the points of a clear.
  static const Color gold = Color(0xFFD6B983);

  /// Graphite: the ink of light tiles.
  static const Color graphite = Color(0xFF15161A);

  /// The look of the Merge tile of [value] (spec §3.2). Its place
  /// `i = log2(value) − 1` picks the color: up to 64, one of the six tiles;
  /// from 128, the tile's own, more intense one, and past 16384 those again.
  /// Each six places raise the sides, up to the third lap.
  MergeTile mergeTile(int value) {
    final index = (math.log(value) / math.ln2).round() - 1;
    final lap = math.min(2, index ~/ 6);
    final color = lap == 0
        ? _mergeCycle[index]
        : _bright[(index - _mergeCycle.length) % _bright.length];
    final digits = '$value'.length;
    return (
      color: color,
      lap: lap,
      numberSize: _numberSizes[math.min(7, digits)],
    );
  }

  /// The text of a Merge value: from 10 000 on, thousands are grouped with a
  /// thin space (specification §5.2).
  static String mergeLabel(int value) {
    final text = '$value';
    if (value < 10000) {
      return text;
    }
    final out = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) {
        out.write(' ');
      }
      out.write(text[i]);
    }
    return out.toString();
  }

  /// [color] with [lightness] added to its HSL lightness and [saturation] to
  /// its saturation, both clamped to [0, 1].
  static Color shade(Color color, double lightness, [double saturation = 0]) {
    final (h, s, l) = _toHsl(color);
    return _fromHsl(
      h,
      (s + saturation).clamp(0.0, 1.0),
      (l + lightness).clamp(0.0, 1.0),
    );
  }

  /// The WCAG relative luminance of [color].
  static double luminance(Color color) {
    double channel(int v) {
      final c = v / 255;
      return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4) * 1;
    }

    final (r, g, b) = _rgb(color);
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
  }

  /// The WCAG contrast ratio between [a] and [b].
  static double contrast(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// Whether [color] is a light tile: luminance above 0.4 (only Hueso).
  static bool isLight(Color color) => luminance(color) > 0.4;

  /// The highlight `hl(c)` of the crown, the edges and the sparks.
  static Color highlight(Color color) =>
      isLight(color) ? shade(color, 0.07) : shade(color, 0.16, 0.02);

  /// The ink of the number on [color].
  static Color ink(Color color) => isLight(color) ? graphite : ivory;

  /// The engraving behind the number: the same figure 0.7 px higher.
  static Color inkShadow(Color color) =>
      isLight(color) ? shade(color, 0.1) : shade(color, -0.24);

  /// The Sort symbol color `tone3(c)`: the first shade toward dark (light
  /// tiles) or light (dark tiles) with a contrast of at least 3.05:1.
  static Color symbol(Color color) {
    final light = isLight(color);
    // The step accumulates like the prototype's loop so the same shade wins.
    for (var d = 0.02; d < 0.95; d += 0.01) {
      final tone = shade(color, light ? -d : d);
      if (contrast(tone, color) >= 3.05) {
        return tone;
      }
    }
    return light ? graphite : ivory;
  }

  /// The left side of a Sort or Merge tile.
  static Color stackSideLeft(Color color) =>
      shade(color, -math.min(0.15, _lightness(color) * 0.45));

  /// The right side of a Sort or Merge tile.
  static Color stackSideRight(Color color) =>
      shade(color, -math.min(0.29, _lightness(color) * 0.62));

  /// The left side of a Lines or Fit tile.
  static Color outlineSideLeft(Color color) =>
      shade(color, -math.min(0.12, _lightness(color) * 0.3));

  /// The right side of a Lines or Fit tile.
  static Color outlineSideRight(Color color) =>
      shade(color, -math.min(0.26, _lightness(color) * 0.5));

  /// The outline of a Lines or Fit tile.
  static Color outline(Color color) =>
      shade(color, isLight(color) ? -0.3 : -0.13, 0.1);

  /// The lightened color a Sort block fades to before it clears.
  static Color anticipation(Color color) =>
      shade(color, isLight(color) ? 0.06 : 0.13, 0.02);

  static double _lightness(Color color) => _toHsl(color).$3;

  static (int, int, int) _rgb(Color color) {
    final argb = color.toARGB32();
    return ((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF);
  }

  static (double, double, double) _toHsl(Color color) {
    final (ri, gi, bi) = _rgb(color);
    final r = ri / 255;
    final g = gi / 255;
    final b = bi / 255;
    final mx = math.max(r, math.max(g, b));
    final mn = math.min(r, math.min(g, b));
    var h = 0.0;
    var s = 0.0;
    final l = (mx + mn) / 2;
    if (mx != mn) {
      final d = mx - mn;
      s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
      if (mx == r) {
        h = (g - b) / d + (g < b ? 6 : 0);
      } else if (mx == g) {
        h = (b - r) / d + 2;
      } else {
        h = (r - g) / d + 4;
      }
      h /= 6;
    }
    return (h, s, l);
  }

  static Color _fromHsl(double h, double s, double l) {
    int byte(double v) => (v * 255).round().clamp(0, 255);
    if (s == 0) {
      final v = byte(l);
      return Color.fromARGB(255, v, v, v);
    }
    final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    double f(double t) {
      var x = t;
      if (x < 0) x += 1;
      if (x > 1) x -= 1;
      if (x < 1 / 6) return p + (q - p) * 6 * x;
      if (x < 1 / 2) return q;
      if (x < 2 / 3) return p + (q - p) * (2 / 3 - x) * 6;
      return p;
    }

    return Color.fromARGB(
      255,
      byte(f(h + 1 / 3)),
      byte(f(h)),
      byte(f(h - 1 / 3)),
    );
  }
}
