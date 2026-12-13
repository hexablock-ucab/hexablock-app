import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The stroke icons of the Ónix interface (spec §2.4, NFR-07c).
///
/// Each icon is the prototype's SVG path data on a 24 × 24 grid, so the
/// app draws the same strokes; [StrokeIcon] scales it to its size.
/// The ranking and account icons are not in the prototype: they follow the
/// same grid, stroke and caps.
abstract final class OnixIcons {
  /// Settings: a hub with eight spokes.
  static const List<String> settings = [
    _circle12r3,
    'M12 2.8v2.4M12 18.8v2.4M2.8 12h2.4M18.8 12h2.4M5.5 5.5l1.7 1.7'
        'M16.8 16.8l1.7 1.7M5.5 18.5l1.7-1.7M16.8 7.2l1.7-1.7',
  ];

  /// Pause: two bars.
  static const List<String> pause = ['M9 6v12M15 6v12'];

  /// Back to home: a chevron to the left.
  static const List<String> back = ['M14.5 6 8.5 12l6 6'];

  /// Opens another screen (the back arrow, mirrored).
  static const List<String> forward = ['M9.5 6 15.5 12l-6 6'];

  /// Undo: a hook arrow to the left.
  static const List<String> undo = [
    'M9 7 4.5 11.5 9 16',
    'M4.5 8.5H14a5.5 5.5 0 0 1 0 11h-2',
  ];

  /// Redo: a hook arrow to the right.
  static const List<String> redo = [
    'm15 7 4.5 4.5L15 16',
    'M19.5 8.5H10a5.5 5.5 0 0 0 0 11h2',
  ];

  /// How to play: a question mark in a circle.
  static const List<String> help = [
    'M3.4 12a8.6 8.6 0 1 0 17.2 0a8.6 8.6 0 1 0 -17.2 0',
    'M9.6 9.6a2.5 2.5 0 1 1 3.4 2.3c-.7.3-1 .8-1 1.5v.5',
    'M11.6 16.9a.4 .4 0 1 0 .8 0a.4 .4 0 1 0 -.8 0',
  ];

  /// Ranking: a podium of three steps.
  static const List<String> ranking = [
    'M4 19.5h16',
    'M5.5 19.5v-5.5h4.2v5.5M9.7 19.5V8.5h4.6v11M14.3 19.5v-8h4.2v8',
  ];

  /// Account of a guest: a head and shoulders.
  static const List<String> account = [
    'M8.4 8.4a3.6 3.6 0 1 0 7.2 0a3.6 3.6 0 1 0 -7.2 0',
    'M5 19.5a7 7 0 0 1 14 0',
  ];

  static const String _cloud =
      'M7 18.5h10.2a4 4 0 0 0 .6-7.95A5.6 5.6 0 0 0 7 10.1a4.2 4.2 0 0 0 0 '
      '8.4Z';

  /// Synced: a cloud with a check.
  static const List<String> syncOk = [_cloud, 'm9.6 14.2 1.8 1.8 3.2-3.4'];

  /// Syncing: a cloud; its arrows are [syncArrows], which turn.
  static const List<String> syncing = [_cloud];

  /// The two arrows of [syncing], turned about (12, 13).
  static const List<String> syncArrows = [
    'M9.6 13a2.6 2.6 0 0 1 4.6-1.4',
    'M14.4 13a2.6 2.6 0 0 1-4.6 1.4',
  ];

  /// Offline: a crossed cloud.
  static const List<String> syncOff = [_cloud, 'M4 4l16 16'];

  /// Play: a filled triangle (the Continue button).
  static const List<String> play = ['M8 5.5v13l11-6.5z'];

  /// A star (HUD and results): filled when earned, outlined when lost.
  static const List<String> star = [
    'M12 2.6l2.75 5.9 6.45.75-4.78 4.4 1.27 6.38L12 16.85 6.31 20.03l1.27-'
        '6.38L2.8 9.25l6.45-.75z',
  ];

  static const String _eye =
      'M2.8 12C2.8 12 6.2 5.8 12 5.8C17.8 5.8 21.2 12 21.2 12'
      'C21.2 12 17.8 18.2 12 18.2C6.2 18.2 2.8 12 2.8 12Z'
      'M9.4 12a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0';

  /// Show what is hidden: an eye.
  static const List<String> eye = [_eye];

  /// Hide it again: the eye crossed out.
  static const List<String> eyeOff = [_eye, 'M4.5 4.5l15 15'];

  /// An email: an envelope.
  static const List<String> mail = [
    'M5.5 6h13a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2V8a2 2 0 0 1 '
        '2-2ZM4 7.5l8 6 8-6',
  ];

  /// Something went wrong: a triangle with a mark.
  static const List<String> warn = ['M12 4.2 21 19.5H3ZM12 10v4.2M12 16.9v.1'];

  /// The light theme: a sun.
  static const List<String> sun = [
    'M8.4 12a3.6 3.6 0 1 0 7.2 0a3.6 3.6 0 1 0 -7.2 0M12 3.4v1.8M12 18.8v1.8'
        'M3.4 12h1.8M18.8 12h1.8M5.9 5.9l1.3 1.3M16.8 16.8l1.3 1.3'
        'M5.9 18.1l1.3-1.3M16.8 7.2l1.3-1.3',
  ];

  /// The dark theme: a moon.
  static const List<String> moon = [
    'M19.5 14.2A8 8 0 0 1 9.8 4.5a8 8 0 1 0 9.7 9.7Z',
  ];

  /// The theme of the system: a screen.
  static const List<String> display = [
    'M4.5 5h15a1.5 1.5 0 0 1 1.5 1.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 '
        '1 3 15.5v-9A1.5 1.5 0 0 1 4.5 5ZM9 20.5h6',
  ];

  /// A locked level: a padlock.
  static const List<String> lock = [
    'M7.5 10.5V8a4.5 4.5 0 0 1 9 0v2.5M6.5 10.5h11a1.5 1.5 0 0 1 1.5 1.5v6'
        'a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 5 18v-6a1.5 1.5 0 0 1 1.5-1.5Z',
  ];

  /// A level with a saved game: a bookmark.
  static const List<String> bookmark = ['M6.5 3.5h11v17L12 16l-5.5 4.5Z'];

  static const String _circle12r3 = 'M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0';

  static final Map<String, Path> _parsed = {};

  /// The path of [data] on the 24 × 24 grid, parsed once.
  static Path pathOf(String data) =>
      _parsed.putIfAbsent(data, () => _SvgPath(data).parse());
}

/// Draws an [OnixIcons] icon: strokes of [strokeWidth] on the 24 grid with
/// round caps and joins, or filled when [fill] is given.
class StrokeIcon extends StatelessWidget {
  /// An icon of [paths] at [size], in [color] (the current icon color by
  /// default).
  const StrokeIcon(
    this.paths, {
    this.size = 22,
    this.color,
    this.strokeWidth = 1.7,
    this.fill,
    this.turn = 0,
    this.turning = const [],
    super.key,
  });

  /// The SVG path data on a 24 × 24 grid.
  final List<String> paths;

  /// The side of the icon.
  final double size;

  /// The stroke color; the [IconTheme] color when null.
  final Color? color;

  /// The stroke width on the 24 grid.
  final double strokeWidth;

  /// The fill, for solid icons (play, earned star).
  final Color? fill;

  /// The turn of [turning], in turns (0 to 1), about (12, 13).
  final double turn;

  /// Paths that turn by [turn] (the sync arrows).
  final List<String> turning;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _StrokeIconPainter(
        paths,
        color ?? IconTheme.of(context).color ?? const Color(0xFFCFCCC5),
        strokeWidth,
        fill,
        turn,
        turning,
      ),
    ),
  );
}

class _StrokeIconPainter extends CustomPainter {
  _StrokeIconPainter(
    this.paths,
    this.color,
    this.strokeWidth,
    this.fill,
    this.turn,
    this.turning,
  );

  final List<String> paths;
  final Color color;
  final double strokeWidth;
  final Color? fill;
  final double turn;
  final List<String> turning;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillPaint = fill == null ? null : (Paint()..color = fill!);
    for (final data in paths) {
      final path = OnixIcons.pathOf(data);
      if (fillPaint != null) {
        canvas.drawPath(path, fillPaint);
      }
      canvas.drawPath(path, stroke);
    }
    if (turning.isNotEmpty) {
      canvas
        ..save()
        ..translate(12, 13)
        ..rotate(turn * 2 * math.pi)
        ..translate(-12, -13);
      for (final data in turning) {
        canvas.drawPath(OnixIcons.pathOf(data), stroke);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StrokeIconPainter old) =>
      old.color != color ||
      old.turn != turn ||
      old.fill != fill ||
      old.paths != paths;
}

/// A reader of the SVG path commands the icons use: M, L, H, V, C, A and Z,
/// absolute and relative, with repeated arguments.
// Adapted from: SVG 1.1, Paths, https://www.w3.org/TR/SVG11/paths.html
class _SvgPath {
  _SvgPath(this._data);

  final String _data;
  int _at = 0;

  static final RegExp _number = RegExp(
    r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  );

  Path parse() {
    final path = Path();
    var x = 0.0;
    var y = 0.0;
    var startX = 0.0;
    var startY = 0.0;
    var command = '';
    while (true) {
      _skipSeparators();
      if (_at >= _data.length) {
        break;
      }
      final char = _data[_at];
      if (RegExp('[MmLlHhVvCcAaZz]').hasMatch(char)) {
        command = char;
        _at++;
        if (command == 'Z' || command == 'z') {
          path.close();
          x = startX;
          y = startY;
          continue;
        }
      }
      final relative = command == command.toLowerCase();
      final dx = relative ? x : 0.0;
      final dy = relative ? y : 0.0;
      switch (command.toUpperCase()) {
        case 'M':
          x = dx + _next();
          y = dy + _next();
          path.moveTo(x, y);
          startX = x;
          startY = y;
          // Further pairs after a move are lines.
          command = relative ? 'l' : 'L';
        case 'L':
          x = dx + _next();
          y = dy + _next();
          path.lineTo(x, y);
        case 'H':
          x = dx + _next();
          path.lineTo(x, y);
        case 'V':
          y = dy + _next();
          path.lineTo(x, y);
        case 'C':
          final x1 = dx + _next();
          final y1 = dy + _next();
          final x2 = dx + _next();
          final y2 = dy + _next();
          x = dx + _next();
          y = dy + _next();
          path.cubicTo(x1, y1, x2, y2, x, y);
        case 'A':
          final rx = _next();
          final ry = _next();
          final rotation = _next();
          final large = _flag();
          final sweep = _flag();
          x = dx + _next();
          y = dy + _next();
          path.arcToPoint(
            Offset(x, y),
            radius: Radius.elliptical(rx, ry),
            rotation: rotation,
            largeArc: large,
            clockwise: sweep,
          );
        default:
          throw FormatException('unknown path command', _data, _at);
      }
    }
    return path;
  }

  void _skipSeparators() {
    while (_at < _data.length && (_data[_at] == ' ' || _data[_at] == ',')) {
      _at++;
    }
  }

  double _next() {
    _skipSeparators();
    final match = _number.matchAsPrefix(_data, _at);
    if (match == null) {
      throw FormatException('a number is missing', _data, _at);
    }
    _at = match.end;
    return double.parse(match.group(0)!);
  }

  // An arc flag is one digit and may touch the next number ("0 1 0 2").
  bool _flag() {
    _skipSeparators();
    final flag = _data[_at];
    _at++;
    return flag == '1';
  }
}

/// [text] with each ★ drawn as the star icon, [size] wide, in [color]:
/// Geist has no ★, and the prototype's system font shows it in the color of
/// the text around it.
TextSpan starredText(String text, Color color, {double size = 11}) {
  final parts = text.split('★');
  return TextSpan(
    children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (i > 0)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: StrokeIcon(
              OnixIcons.star,
              size: size,
              strokeWidth: 1.4,
              color: color,
              fill: color,
            ),
          ),
        TextSpan(text: parts[i]),
      ],
    ],
  );
}
