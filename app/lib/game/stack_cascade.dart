import 'package:hexablock_application/hexablock_application.dart';

import '../theme/onix_motion.dart';
import 'motion_cue.dart';

/// One tile flying from the top of a stack to the top of another, as
/// `[from]`/`[to]` positions and levels (0 is the bottom tile). [peakFrom]
/// and [peakTo] are the top levels of both stacks, which set the arc, and
/// [progress] is already eased (0 to 1).
typedef FlyingTile = ({
  String fill,
  List<int> from,
  int fromLevel,
  List<int> to,
  int toLevel,
  int peakFrom,
  int peakTo,
  double progress,
});

/// One tile drawn apart from its stack: lit before a block leaves, then
/// shrinking as it leaves ([light] 0 to 1, [scale] 1 to 0).
typedef LooseTile = ({
  String fill,
  List<int> at,
  int level,
  double light,
  double scale,
  double opacity,
});

/// What the board shows at one moment of a cascade.
typedef StackFrame = ({
  BoardView board,
  List<FlyingTile> flights,
  List<LooseTile> loose,
});

/// The Onix sequence of a stack cascade (spec §7.2, SORT-1 to SORT-4):
/// replays the `stack-transferred` and `block-removed` effects of a move,
/// one at a time, on the board the player saw before it.
///
/// It decides no rule: each effect says which cells and how many tiles, and
/// the replay only moves or removes that many tiles from the top. Times and
/// curves come from [OnixMotion]; with [reduced] motion a transfer and a
/// removal are fades (§8).
class StackCascade {
  /// The cascade of [effects] played on [before], the board with the placed
  /// stack already on its cell.
  StackCascade(BoardView before, List<Effect> effects, {this.reduced = false})
    : _cells = [for (final cell in before.cells) cell.position],
      _start = {
        for (final cell in before.cells) _key(cell.position): cell.fills,
      } {
    var at = Duration.zero;
    final fills = {
      for (final entry in _start.entries) entry.key: [...entry.value],
    };
    for (final effect in effects) {
      final n = effect.amount;
      if (n <= 0) {
        continue;
      }
      if (effect.kind == transferKind && effect.cells.length == 2) {
        final from = fills[_key(effect.cells[0])];
        final to = fills[_key(effect.cells[1])];
        if (from == null || to == null || from.length < n) {
          continue;
        }
        final step = _Transfer(
          at,
          effect.cells[0],
          effect.cells[1],
          n,
          from.last,
          from.length,
          to.length,
          reduced: reduced,
        );
        _steps.add(step);
        at += step.length;
        to.addAll(from.sublist(from.length - n));
        from.removeRange(from.length - n, from.length);
      } else if (effect.kind == removalKind && effect.cells.length == 1) {
        final stack = fills[_key(effect.cells[0])];
        if (stack == null || stack.length < n) {
          continue;
        }
        final step = _Removal(
          at,
          effect.cells[0],
          n,
          stack.last,
          stack.length,
          reduced: reduced,
        );
        _steps.add(step);
        at += step.length;
        stack.removeRange(stack.length - n, stack.length);
      }
    }
    _duration = at;
  }

  /// The effect kind of a transfer.
  static final String transferKind = EffectKind.stackTransferred.id;

  /// The effect kind of a removed block.
  static const removalKind = 'block-removed';

  /// Whether [effects] hold a step this sequence plays.
  static bool plays(List<Effect> effects) => effects.any(
    (e) => (e.kind == transferKind || e.kind == removalKind) && e.amount > 0,
  );

  /// Whether the steps are fades instead of flights.
  final bool reduced;

  final List<List<int>> _cells;
  final Map<String, List<String>> _start;
  final List<_Step> _steps = [];
  Duration _duration = Duration.zero;

  /// How long the whole cascade lasts.
  Duration get duration => _duration;

  /// What happens along the cascade, oldest first.
  List<MotionCue> get cues => [for (final step in _steps) ...step.cues];

  /// What the board shows [t] after the cascade starts.
  StackFrame frameAt(Duration t) {
    final fills = {
      for (final entry in _start.entries) entry.key: [...entry.value],
    };
    final hidden = <String>{};
    final flights = <FlyingTile>[];
    final loose = <LooseTile>[];
    for (final step in _steps) {
      step.apply(t, fills, hidden, flights, loose);
    }
    return (
      board: BoardView([
        for (final position in _cells)
          CellView(
            position,
            fills[_key(position)]!,
            hidden.contains(_key(position))
                ? ''
                : _topRun(fills[_key(position)]!),
            const [],
          ),
      ]),
      flights: flights,
      loose: loose,
    );
  }

  static String _key(List<int> position) => position.join(',');

  static String _topRun(List<String> fills) {
    if (fills.isEmpty) {
      return '';
    }
    var n = 0;
    while (n < fills.length && fills[fills.length - 1 - n] == fills.last) {
      n++;
    }
    return '$n';
  }
}

double _ms(Duration d) => d.inMicroseconds / 1000;

double _clamp(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

abstract class _Step {
  _Step(this.start);

  final Duration start;

  Duration get length;

  Iterable<MotionCue> get cues;

  /// Changes [fills] and adds what moves at [t]; a step that has not started
  /// changes nothing, and one that ended leaves only its result.
  void apply(
    Duration t,
    Map<String, List<String>> fills,
    Set<String> hidden,
    List<FlyingTile> flights,
    List<LooseTile> loose,
  );
}

class _Transfer extends _Step {
  _Transfer(
    super.start,
    this.from,
    this.to,
    this.n,
    this.fill,
    this.fromHeight,
    this.toHeight, {
    required this.reduced,
  });

  final List<int> from;
  final List<int> to;
  final int n;
  final String fill;
  final int fromHeight;
  final int toHeight;
  final bool reduced;

  @override
  Duration get length => reduced
      ? OnixMotion.sortFade
      : OnixMotion.sortStagger * (n - 1) + OnixMotion.sortFly;

  @override
  Iterable<MotionCue> get cues sync* {
    for (var i = 0; i < (reduced ? 1 : n); i++) {
      yield (
        at: reduced
            ? start + length
            : start + OnixMotion.sortStagger * i + OnixMotion.sortFly,
        kind: CueKind.tileLands,
        cells: [to],
        level: toHeight + i,
        fill: fill,
        step: i,
        amount: 1,
      );
    }
  }

  @override
  void apply(
    Duration t,
    Map<String, List<String>> fills,
    Set<String> hidden,
    List<FlyingTile> flights,
    List<LooseTile> loose,
  ) {
    if (t < start) {
      return;
    }
    final source = fills[StackCascade._key(from)]!;
    final target = fills[StackCascade._key(to)]!;
    final local = _ms(t - start);
    if (t >= start + length) {
      source.removeRange(source.length - n, source.length);
      target.addAll(List.filled(n, fill));
      return;
    }
    hidden
      ..add(StackCascade._key(from))
      ..add(StackCascade._key(to));
    if (reduced) {
      // The block fades out on the source and in on the target (§8).
      final e = _clamp(local / _ms(OnixMotion.sortFade));
      source.removeRange(source.length - n, source.length);
      for (var i = 0; i < n; i++) {
        loose
          ..add((
            fill: fill,
            at: from,
            level: fromHeight - 1 - i,
            light: 0,
            scale: 1,
            opacity: 1 - e,
          ))
          ..add((
            fill: fill,
            at: to,
            level: toHeight + i,
            light: 0,
            scale: 1,
            opacity: e,
          ));
      }
      return;
    }
    var started = 0;
    var landed = 0;
    for (var i = 0; i < n; i++) {
      final own = local - i * _ms(OnixMotion.sortStagger);
      if (own < 0) {
        break;
      }
      started++;
      final e = own / _ms(OnixMotion.sortFly);
      if (e >= 1) {
        landed++;
        continue;
      }
      flights.add((
        fill: fill,
        from: from,
        fromLevel: fromHeight - 1 - i,
        to: to,
        toLevel: toHeight + i,
        peakFrom: fromHeight - 1,
        peakTo: toHeight + n - 1,
        progress: OnixMotion.easeInOutCubic.transform(e),
      ));
    }
    source.removeRange(source.length - started, source.length);
    target.addAll(List.filled(landed, fill));
  }
}

class _Removal extends _Step {
  _Removal(
    super.start,
    this.at,
    this.n,
    this.fill,
    this.height, {
    required this.reduced,
  });

  final List<int> at;
  final int n;
  final String fill;
  final int height;
  final bool reduced;

  Duration get _retire => OnixMotion.sortStep * (n - 1) + OnixMotion.sortTile;

  @override
  Duration get length =>
      reduced ? OnixMotion.reducedClear : OnixMotion.sortAntic + _retire;

  @override
  Iterable<MotionCue> get cues sync* {
    for (var j = 0; j < n && !reduced; j++) {
      yield (
        at: start + OnixMotion.sortAntic + OnixMotion.sortStep * j,
        kind: CueKind.tileLeaves,
        cells: [at],
        level: height - 1 - j,
        fill: fill,
        step: j,
        amount: 1,
      );
    }
    yield (
      at: start + length,
      kind: CueKind.blockGone,
      cells: [at],
      level: height - n,
      fill: fill,
      step: 0,
      amount: n,
    );
  }

  @override
  void apply(
    Duration t,
    Map<String, List<String>> fills,
    Set<String> hidden,
    List<FlyingTile> flights,
    List<LooseTile> loose,
  ) {
    if (t < start) {
      return;
    }
    final stack = fills[StackCascade._key(at)]!;
    stack.removeRange(stack.length - n, stack.length);
    if (t >= start + length) {
      return;
    }
    hidden.add(StackCascade._key(at));
    final local = _ms(t - start);
    if (reduced) {
      // The block fades out in 200 ms (§8).
      final e = _clamp(local / _ms(OnixMotion.reducedClear));
      for (var j = 0; j < n; j++) {
        loose.add((
          fill: fill,
          at: at,
          level: height - 1 - j,
          light: 0,
          scale: 1,
          opacity: 1 - e,
        ));
      }
      return;
    }
    final antic = _ms(OnixMotion.sortAntic);
    if (local < antic) {
      final light = OnixMotion.easeInOutCubic.transform(local / antic);
      for (var level = height - n; level < height; level++) {
        loose.add((
          fill: fill,
          at: at,
          level: level,
          light: light,
          scale: 1,
          opacity: 1,
        ));
      }
      return;
    }
    // From the top down, each tile shrinks 60 ms after the one above.
    for (var j = 0; j < n; j++) {
      final own =
          (local - antic - j * _ms(OnixMotion.sortStep)) /
          _ms(OnixMotion.sortTile);
      final level = height - 1 - j;
      if (own >= 1) {
        continue;
      }
      loose.add((
        fill: fill,
        at: at,
        level: level,
        light: 1,
        scale: own <= 0 ? 1 : 1 - OnixMotion.easeInCubic.transform(own),
        opacity: 1,
      ));
    }
  }
}
