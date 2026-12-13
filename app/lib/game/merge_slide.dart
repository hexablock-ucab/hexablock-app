import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';

import '../theme/onix_motion.dart';
import 'motion_cue.dart';

/// One Merge tile drawn apart from the board: sliding from [from] to [to]
/// ([progress] already eased) and stretched along the swipe by [stretch]
/// (0 to 1), or pulsing after a merge ([scale], additive [light]) while its
/// number swaps from [oldLabel] to [label], or growing in as a new tile.
typedef SlidingTile = ({
  List<int> from,
  List<int> to,
  String label,
  double progress,
  double stretch,
  double scale,
  double light,
  double opacity,
  String oldLabel,
  double labelScale,
  double labelOpacity,
});

/// A ring that widens around the tile on [at] after a great merge,
/// [progress] 0 to 1, already eased.
typedef MergeRing = ({List<int> at, double progress});

/// What the board shows at one moment of a swipe: the [board] without the
/// animated [tiles], and the [rings] under them.
typedef MergeFrame = ({
  BoardView board,
  List<SlidingTile> tiles,
  List<MergeRing> rings,
});

/// The Onix sequence of a Merge swipe (spec §7.5, MERGE-2, MERGE-3): every
/// tile slides to where the `tiles-slid` effect says, the `tiles-merged`
/// tiles pulse one after another from the smallest, and the
/// `tile-spawned` tile grows in.
///
/// It decides no rule: the effects and the board after the move say where
/// each tile went and what it became. Times and curves come from
/// [OnixMotion] and the prototype; with [reduced] motion nothing stretches
/// or pulses and the new tile fades in (§8).
class MergeSlide {
  /// The swipe from [before] to [after], the boards around the move, with
  /// the effects of the move.
  MergeSlide(
    BoardView before,
    BoardView after,
    List<Effect> effects, {
    this.reduced = false,
  }) : _before = before,
       _after = after {
    for (final effect in effects) {
      final cells = effect.cells;
      if (effect.kind == slidKind) {
        for (var i = 0; i + 1 < cells.length; i += 2) {
          _moves[_key(cells[i])] = cells[i + 1];
        }
      } else if (effect.kind == mergedKind) {
        _merged.addAll(cells.map(_key));
      } else if (effect.kind == spawnedKind && cells.isNotEmpty) {
        _spawn = _key(cells.first);
      }
    }
    final labels = {for (final c in after.cells) _key(c.position): c.label};
    final order = [..._merged]
      ..sort((a, b) => _value(labels[a]).compareTo(_value(labels[b])));
    var bumpsEnd = _slideMs;
    for (var j = 0; j < order.length; j++) {
      final value = _value(labels[order[j]]);
      final start = reduced
          ? _slideMs
          : _slideMs +
                j * OnixMotion.mStagger.inMilliseconds +
                (value >= 128 ? OnixMotion.mHit.inMilliseconds : 0);
      _bumpStart[order[j]] = start;
      bumpsEnd = math.max(bumpsEnd, start + _bumpMs);
    }
    _spawnStart = bumpsEnd + OnixMotion.mSpawnDelay.inMilliseconds;
    _cues = [..._cuesOf(order, labels, bumpsEnd)];
    final end = _spawn == null ? bumpsEnd : _spawnStart + _spawnMs;
    _duration = _time(end);
  }

  Iterable<MotionCue> _cuesOf(
    List<String> order,
    Map<String, String> labels,
    double bumpsEnd,
  ) sync* {
    final cells = {for (final c in _after.cells) _key(c.position): c.position};
    MotionCue cue(double at, CueKind kind, List<String> keys, int step) => (
      at: _time(at),
      kind: kind,
      cells: [for (final key in keys) cells[key]!],
      level: 0,
      fill: keys.isEmpty ? '' : 'merge-${labels[keys.last]}',
      step: step,
      amount: kind == CueKind.tileSpawns ? 0 : _value(labels[keys.last]),
    );
    for (var j = 0; j < order.length; j++) {
      yield cue(_bumpStart[order[j]]!, CueKind.tileMerges, [order[j]], j);
    }
    if (order.isNotEmpty) {
      yield cue(bumpsEnd, CueKind.tilesMerged, order, 0);
    }
    if (_spawn case final spawn?) {
      yield cue(_spawnStart, CueKind.tileSpawns, [spawn], 0);
    }
  }

  static Duration _time(double ms) =>
      OnixMotion.mSlide * (ms / OnixMotion.mSlide.inMilliseconds);

  /// The kinds of the effects it plays.
  static final String slidKind = EffectKind.tilesSlid.id;

  /// See [slidKind].
  static const mergedKind = 'tiles-merged';

  /// See [slidKind].
  static const spawnedKind = 'tile-spawned';

  /// Whether the player asked for reduced motion.
  final bool reduced;

  final BoardView _before;
  final BoardView _after;
  final Map<String, List<int>> _moves = {};
  final Set<String> _merged = {};
  final Map<String, double> _bumpStart = {};
  String? _spawn;
  late final double _spawnStart;

  late final Duration _duration;

  /// How long the whole swipe plays.
  Duration get duration => _duration;

  late final List<MotionCue> _cues;

  /// What happens along the swipe, oldest first: each merge, from the
  /// smallest, with its value.
  List<MotionCue> get cues => _cues;

  /// The value a merge has to reach to be celebrated with a ring and sparks
  /// (spec §7.5).
  static const int great = 256;

  /// Whether [effects] hold a swipe to play.
  static bool plays(List<Effect> effects) =>
      effects.any((e) => e.kind == slidKind || e.kind == spawnedKind);

  double get _slideMs => reduced
      ? OnixMotion.mReducedSlide.inMilliseconds * 1.0
      : OnixMotion.mSlide.inMilliseconds * 1.0;

  double get _bumpMs => reduced
      ? OnixMotion.mReducedFade.inMilliseconds * 1.0
      : OnixMotion.mBump.inMilliseconds * 1.0;

  double get _spawnMs => reduced
      ? OnixMotion.mReducedFade.inMilliseconds * 1.0
      : OnixMotion.mSpawn.inMilliseconds * 1.0;

  /// The frame of the swipe [at] its own time.
  MergeFrame frameAt(Duration at) {
    final t = at.inMicroseconds / 1000;
    if (at >= duration) {
      return (
        board: _after,
        tiles: const <SlidingTile>[],
        rings: const <MergeRing>[],
      );
    }
    if (t < _slideMs) {
      final e = OnixMotion.easeOutCubic.transform(t / _slideMs);
      return (
        board: _emptied(_before, (_) => true),
        tiles: [
          for (final cell in _before.cells)
            if (cell.label.isNotEmpty)
              _tile(
                cell.position,
                _moves[_key(cell.position)] ?? cell.position,
                cell.label,
                progress: e,
                stretch: reduced || !_moves.containsKey(_key(cell.position))
                    ? 0
                    : math.sin(math.pi * e),
              ),
        ],
        rings: const <MergeRing>[],
      );
    }
    final tiles = <SlidingTile>[];
    for (final cell in _after.cells) {
      final key = _key(cell.position);
      final start = _bumpStart[key];
      if (start != null && t < start + _bumpMs) {
        tiles.add(_bump(cell, t - start));
      } else if (key == _spawn && t >= _spawnStart) {
        tiles.add(_spawned(cell, t - _spawnStart));
      }
    }
    return (
      board: _emptied(
        _after,
        (key) => key == _spawn || tiles.any((tile) => _key(tile.to) == key),
      ),
      tiles: tiles,
      rings: [
        for (final cue in cues)
          if (cue.kind == CueKind.tileMerges && cue.amount >= great)
            if (_ringAt(t - cue.at.inMicroseconds / 1000) case final p?)
              (at: cue.cells.single, progress: p),
      ],
    );
  }

  // How wide the ring of a great merge is [t] ms after it, or null when
  // there is none.
  double? _ringAt(double t) {
    final p = t / OnixMotion.mRing.inMilliseconds;
    return reduced || p < 0 || p >= 1
        ? null
        : OnixMotion.easeOutCubic.transform(p);
  }

  SlidingTile _bump(CellView cell, double t) {
    final value = _value(cell.label);
    final old = value >= 4 ? '${value ~/ 2}' : '';
    if (reduced) {
      final p = (t / _bumpMs).clamp(0.0, 1.0);
      return _tile(cell.position, cell.position, cell.label, light: 1 - p);
    }
    if (t < 0) {
      return _tile(
        cell.position,
        cell.position,
        cell.label,
        scale: .88,
        light: .5,
        oldLabel: old,
      );
    }
    final e = (t / _bumpMs).clamp(0.0, 1.0);
    final scale = e < .4
        ? _lerp(.88, 1.22, OnixMotion.easeOutCubic.transform(e / .4))
        : _lerp(1.22, 1, OnixMotion.easeOutBack.transform((e - .4) / .6));
    // The old number shrinks to .6 and fades in 50 ms; the new one enters
    // from 1.3 in 110 ms.
    if (t < 50) {
      return _tile(
        cell.position,
        cell.position,
        cell.label,
        scale: scale,
        light: .5 * (1 - e),
        oldLabel: old,
        labelScale: 1 - .4 * t / 50,
        labelOpacity: 1 - t / 50,
      );
    }
    final n = ((t - 50) / 110).clamp(0.0, 1.0);
    return _tile(
      cell.position,
      cell.position,
      cell.label,
      scale: scale,
      light: .5 * (1 - e),
      labelScale: _lerp(1.3, 1, OnixMotion.easeOutCubic.transform(n)),
    );
  }

  SlidingTile _spawned(CellView cell, double t) {
    final p = (t / _spawnMs).clamp(0.0, 1.0);
    return reduced
        ? _tile(cell.position, cell.position, cell.label, opacity: p)
        : _tile(
            cell.position,
            cell.position,
            cell.label,
            scale: OnixMotion.easeOutBack.transform(p),
          );
  }

  static SlidingTile _tile(
    List<int> from,
    List<int> to,
    String label, {
    double progress = 1,
    double stretch = 0,
    double scale = 1,
    double light = 0,
    double opacity = 1,
    String oldLabel = '',
    double labelScale = 1,
    double labelOpacity = 1,
  }) => (
    from: from,
    to: to,
    label: label,
    progress: progress,
    stretch: stretch,
    scale: scale,
    light: light,
    opacity: opacity,
    oldLabel: oldLabel,
    labelScale: labelScale,
    labelOpacity: labelOpacity,
  );

  static BoardView _emptied(BoardView board, bool Function(String) hide) =>
      BoardView([
        for (final cell in board.cells)
          hide(_key(cell.position))
              ? CellView(cell.position, const [], '', cell.marks)
              : cell,
      ]);

  static int _value(String? label) => int.tryParse(label ?? '') ?? 0;

  static String _key(List<int> cell) => cell.join(',');

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
