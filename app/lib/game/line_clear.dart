import 'dart:math' as math;
import 'dart:ui';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../theme/onix_motion.dart';
import 'motion_cue.dart';

/// One tile drawn apart from the board while it seats or clears: [scale]
/// around its cell, [light] 0 to 1 of the additive flash and [opacity].
typedef LineCell = ({
  List<int> at,
  String fill,
  double scale,
  double light,
  double opacity,
});

/// What the board shows at one moment of a placement: the [board] without
/// the animated [cells], and the [shake] offset of the stage.
typedef LineFrame = ({BoardView board, List<LineCell> cells, Offset shake});

/// The state of the combo label at one moment: it fades and grows in,
/// holds, then fades out [rise] pixels up.
typedef LabelFrame = ({double opacity, double scale, double rise});

/// The Onix sequence of placing a piece in Hexa Lines (spec §7.3, LINES-2):
/// each placed cell seats (1.04 → .96 → 1), and, when the move cleared
/// lines, they flash and leave in a wave that starts at the piece.
///
/// It decides no rule: the `lines-cleared` effect says which cells went and
/// how many lines they were. The rings of the wave are steps between
/// neighbors of the board's topology (ADR-0004), so square cells work too.
/// Times and curves come from [OnixMotion] and the prototype; with [reduced]
/// motion the cells only fade (§8).
class LineClear {
  /// The placement of the piece on [placed] cells of [before], the board
  /// with the piece already on it, followed by the effects of its move.
  LineClear(
    BoardView before,
    List<List<int>> placed,
    List<Effect> effects,
    ITopology topology, {
    this.reduced = false,
  }) : _before = before,
       _placed = [for (final cell in placed) _key(cell)] {
    final clear = effects.where((e) => e.kind == clearKind).firstOrNull;
    _lines = clear?.amount ?? 0;
    final cleared = [
      for (final cell in clear?.cells ?? const <List<int>>[]) _key(cell),
    ];
    _rings = _ringsFrom(topology, placed, clear?.cells ?? const <List<int>>[]);
    _cleared = cleared.toSet();
    final start = reduced ? Duration.zero : OnixMotion.lineWait;
    _flashStart = _lines >= 2 && !reduced ? start + OnixMotion.hitStop : start;
    final lastRing = _rings.values.fold(0, math.max);
    final clearEnd = _cleared.isEmpty
        ? Duration.zero
        : reduced
        ? OnixMotion.reducedClear
        : _flashStart +
              OnixMotion.lineFlash +
              OnixMotion.lineStep * lastRing +
              OnixMotion.lineShrink;
    final seatEnd = reduced || _placed.isEmpty
        ? Duration.zero
        : OnixMotion.lineLandStagger * (_placed.length - 1) +
              OnixMotion.lineLand;
    duration = clearEnd > seatEnd ? clearEnd : seatEnd;
    if (_cleared.isNotEmpty) {
      cues = [..._cuesOf(clear!.cells, clearEnd)];
    }
  }

  Iterable<MotionCue> _cuesOf(List<List<int>> cells, Duration end) sync* {
    final fills = {
      for (final cell in _before.cells)
        _key(cell.position): cell.fills.isEmpty ? '' : cell.fills.last,
    };
    MotionCue cue(
      Duration at,
      CueKind kind,
      List<List<int>> cells, {
      String fill = '',
      int step = 0,
      int amount = 1,
    }) => (
      at: at,
      kind: kind,
      cells: cells,
      level: 0,
      fill: fill,
      step: step,
      amount: amount,
    );
    yield cue(_flashStart, CueKind.linesStruck, cells, amount: _lines);
    for (final cell in cells) {
      final ring = _rings[_key(cell)] ?? 0;
      if (!reduced) {
        yield cue(
          _flashStart + OnixMotion.lineFlash + OnixMotion.lineStep * ring,
          CueKind.cellLeaves,
          [cell],
          fill: fills[_key(cell)] ?? '',
          step: ring,
        );
      }
    }
    final rings = {for (final cell in cells) _rings[_key(cell)] ?? 0};
    if (reduced) {
      // All the cells fade at once, on the first note of the wave.
      yield cue(_flashStart, CueKind.ringLeaves, const []);
    }
    for (final ring in reduced ? const <int>{} : rings) {
      yield cue(
        _flashStart + OnixMotion.lineFlash + OnixMotion.lineStep * ring,
        CueKind.ringLeaves,
        const [],
        step: ring,
      );
    }
    yield cue(end, CueKind.linesGone, cells, amount: _lines);
  }

  /// The kind of the effect that clears lines.
  static const clearKind = 'lines-cleared';

  /// The rows of [board] that putting a piece on the cells [placed] would
  /// fill, in the order of the board's [topology]; only the drawing of a
  /// held piece asks (spec §7.1), the rules find the lines they clear.
  static List<List<List<int>>> rowsFilledBy(
    List<List<int>> placed,
    BoardView board,
    ITopology topology,
  ) {
    final own = {for (final cell in placed) _key(cell)};
    final filled = {
      ...own,
      for (final cell in board.cells)
        if (cell.fills.isNotEmpty) _key(cell.position),
    };
    final cells = {for (final cell in board.cells) Coordinate(cell.position)};
    return [
      for (var axis = 0; axis < topology.axisCount; axis++)
        for (final row in topology.rowsAlong(axis, cells))
          if (row.length > 1 &&
              row.any((at) => own.contains(_key(_numbers(at)))) &&
              row.every((at) => filled.contains(_key(_numbers(at)))))
            [for (final at in row) _numbers(at)],
    ];
  }

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];

  /// How long a combo label stays on screen.
  static final labelLength =
      OnixMotion.labelIn + OnixMotion.labelHold + OnixMotion.labelOut;

  /// Whether the player asked for reduced motion.
  final bool reduced;

  final BoardView _before;
  final List<String> _placed;
  late final int _lines;
  late final Set<String> _cleared;
  late final Map<String, int> _rings;
  late final Duration _flashStart;

  /// How long the whole placement plays.
  late final Duration duration;

  /// What happens along the line clear; nothing when no line was completed.
  List<MotionCue> cues = const [];

  /// How many lines the move cleared (0 when none).
  int get lines => _lines;

  /// The label of a combo [at] its own time since it appeared.
  static LabelFrame labelAt(Duration at, {bool reduced = false}) {
    final t = at.inMicroseconds / 1000;
    final inMs = OnixMotion.labelIn.inMilliseconds;
    final holdEnd = inMs + OnixMotion.labelHold.inMilliseconds;
    if (t < inMs) {
      final p = OnixMotion.easeOutCubic.transform(t / inMs);
      return (opacity: p, scale: reduced ? 1 : _lerp(.92, 1, p), rise: 0);
    }
    if (t <= holdEnd) {
      return (opacity: 1, scale: 1, rise: 0);
    }
    final out = ((t - holdEnd) / OnixMotion.labelOut.inMilliseconds).clamp(
      0.0,
      1.0,
    );
    final p = OnixMotion.easeOutCubic.transform(out);
    return (opacity: 1 - p, scale: 1, rise: reduced ? 0 : 12 * p);
  }

  /// The frame of the placement [at] its own time.
  LineFrame frameAt(Duration at) {
    final t = at.inMicroseconds / 1000;
    final done = at >= duration;
    final animated = <String, LineCell>{};
    final fills = {
      for (final cell in _before.cells) _key(cell.position): cell.fills,
    };
    if (!reduced && !done) {
      for (var j = 0; j < _placed.length; j++) {
        final key = _placed[j];
        final scale = _seat(t - j * OnixMotion.lineLandStagger.inMilliseconds);
        if (scale != 1) {
          animated[key] = _cell(key, fills[key], scale: scale);
        }
      }
    }
    if (!done) {
      for (final key in _cleared) {
        final cell = _clearing(key, fills[key], t);
        if (cell != null) {
          animated[key] = cell;
        }
      }
    }
    final board = BoardView([
      for (final cell in _before.cells)
        animated.containsKey(_key(cell.position)) ||
                (_cleared.contains(_key(cell.position)) &&
                    (done || t >= _flashStart.inMilliseconds))
            ? CellView(cell.position, const [], '', cell.marks)
            : cell,
    ]);
    return (
      board: board,
      cells: [
        for (final cell in animated.values)
          if (cell.scale > 0 && cell.opacity > 0) cell,
      ],
      shake: done ? Offset.zero : _shake(t),
    );
  }

  LineCell? _clearing(String key, List<String>? fills, double t) {
    final flash0 = _flashStart.inMicroseconds / 1000;
    if (t < flash0) {
      return null;
    }
    if (reduced) {
      final p = (t / OnixMotion.reducedClear.inMilliseconds).clamp(0.0, 1.0);
      return _cell(key, fills, opacity: 1 - p);
    }
    final flash = OnixMotion.lineFlash.inMilliseconds;
    final light = ((t - flash0) / flash).clamp(0.0, 1.0);
    final waveStart =
        flash0 +
        flash +
        (_rings[key] ?? 0) * OnixMotion.lineStep.inMilliseconds;
    final p = ((t - waveStart) / OnixMotion.lineShrink.inMilliseconds).clamp(
      0.0,
      1.0,
    );
    final e = OnixMotion.easeInCubic.transform(p);
    final scale = e < .35
        ? _lerp(1, 1.12, e / .35)
        : _lerp(1.12, 0, (e - .35) / .65);
    return _cell(key, fills, scale: scale, light: light);
  }

  // The seat of one cell [t] ms after it starts: 1.04 to .96 in 60 % of
  // the time, then back to 1 with easeOutBack.
  static double _seat(double t) {
    final length = OnixMotion.lineLand.inMilliseconds;
    if (t <= 0) {
      return 1.04;
    }
    if (t >= length) {
      return 1;
    }
    final e = t / length;
    return e < .6
        ? _lerp(1.04, .96, e / .6)
        : _lerp(.96, 1, OnixMotion.easeOutBack.transform((e - .6) / .4));
  }

  // The damped shake of a combo (3 px, 140 ms), from the prototype.
  Offset _shake(double t) {
    if (reduced || _lines < 2) {
      return Offset.zero;
    }
    final p =
        (t - _flashStart.inMicroseconds / 1000) /
        OnixMotion.shake.inMilliseconds;
    if (p < 0 || p >= 1) {
      return Offset.zero;
    }
    final a = OnixMotion.shakeAmp * (1 - p);
    return Offset(
      a * math.sin(p * math.pi * 7),
      a * .6 * math.cos(p * math.pi * 9),
    );
  }

  static LineCell _cell(
    String key,
    List<String>? fills, {
    double scale = 1,
    double light = 0,
    double opacity = 1,
  }) => (
    at: [for (final part in key.split(',')) int.parse(part)],
    fill: fills == null || fills.isEmpty ? '' : fills.last,
    scale: scale,
    light: light,
    opacity: opacity,
  );

  // The steps between neighbors from the nearest placed cell to each
  // cleared cell, found breadth-first on [topology].
  static Map<String, int> _ringsFrom(
    ITopology topology,
    List<List<int>> placed,
    List<List<int>> cleared,
  ) {
    final wanted = {for (final cell in cleared) _key(cell)};
    final rings = <String, int>{};
    var frontier = [for (final cell in placed) Coordinate(cell)];
    final seen = {for (final c in frontier) _keyOf(c)};
    for (var ring = 0; frontier.isNotEmpty && ring < 64; ring++) {
      final next = <Coordinate>[];
      for (final at in frontier) {
        final key = _keyOf(at);
        if (wanted.contains(key)) {
          rings[key] = ring;
        }
        for (final n in topology.neighborsOf(at)) {
          if (seen.add(_keyOf(n))) {
            next.add(n);
          }
        }
      }
      if (rings.length == wanted.length) {
        break;
      }
      frontier = next;
    }
    return rings;
  }

  static String _key(List<int> cell) => cell.join(',');

  static String _keyOf(Coordinate at) =>
      [for (var i = 0; i < at.dimension; i++) at.component(i)].join(',');

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
