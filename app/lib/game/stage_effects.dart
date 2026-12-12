import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../rendering/onix/onix_colors.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';

/// Points that float over the stage now: the [text], where it is and how
/// opaque, with its [size] and [color].
typedef FloatShown = ({
  Offset at,
  String text,
  double opacity,
  double size,
  Color color,
});

/// The effects over the whole game screen (spec §5.6, the prototype's
/// «capa de efectos»): particles, sparks, the orbs that take the points to
/// the HUD and the «+N» that float. Nothing here decides the game: the
/// screen asks for an effect and the layer plays it until it ends.
///
/// With [reduced] motion there are no particles nor orbs, and the points
/// only show and go (§8).
class StageEffects extends ChangeNotifier {
  /// A layer that moves on the ticker of [vsync]; [random] scatters the
  /// particles.
  StageEffects(TickerProvider vsync, {math.Random? random})
    : _random = random ?? math.Random() {
    _ticker = vsync.createTicker(_tick);
  }

  final math.Random _random;
  late final Ticker _ticker;

  /// Whether the player asked for reduced motion.
  bool reduced = false;

  // The time of the layer: it only runs while something plays.
  Duration _now = Duration.zero;
  Duration _base = Duration.zero;

  final List<_Particle> _particles = [];
  final List<_Orb> _orbs = [];
  final List<_Float> _floats = [];

  static const double _upward = 40;
  static const double _orbRadius = 11;
  static const int _trailLength = 8;

  /// How many particles and sparks are burning.
  int get particleCount => _particles.length;

  /// Where the flying orbs are.
  List<Offset> get orbsAt => [for (final orb in _orbs) orb.at(_now)];

  /// The points that float now.
  List<FloatShown> get floatsShown => [
    for (final float in _floats) float.at(_now),
  ];

  /// Scatters [count] particles of [color] from [at], and an ivory one when
  /// [withIvory], at about [speed] pixels per second.
  void burst(
    Offset at,
    Color color, {
    int count = 3,
    double speed = 90,
    bool withIvory = true,
  }) {
    if (reduced) {
      return;
    }
    for (var i = 0; i < count + (withIvory ? 1 : 0); i++) {
      final angle = _random.nextDouble() * 2 * math.pi;
      final v = speed * (.5 + _random.nextDouble() * .7);
      _particles.add((
        from: at,
        speed: Offset(math.cos(angle) * v, math.sin(angle) * v - _upward),
        born: _now,
        life: OnixMotion.burst + OnixMotion.burstSpread * _random.nextDouble(),
        radius: 1.6 + _random.nextDouble() * 1.8,
        color: i < count ? color : OnixColors.ivory,
        isLine: false,
      ));
    }
    _play();
  }

  /// Throws eight sparks of [color] around a tile of [radius] at [at].
  void sparks(Offset at, double radius, Color color) {
    if (reduced) {
      return;
    }
    const count = 8;
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + i * math.pi * 2 / count;
      final way = Offset(math.cos(angle), math.sin(angle));
      final v = 120 + _random.nextDouble() * 40;
      _particles.add((
        from: at + Offset(way.dx * radius * .8, way.dy * radius * .7),
        speed: way * v,
        born: _now,
        life: OnixMotion.spark,
        radius: 1.4,
        color: color,
        isLine: true,
      ));
    }
    _play();
  }

  /// Floats [text] from [at], its baseline there, 28 pixels up.
  void float(
    Offset at,
    String text, {
    double size = 17,
    Color color = OnixColors.ivory,
  }) {
    _floats.add(_Float(at, text, size, color, _now, reduced: reduced));
    _play();
  }

  /// Sends an orb of [color] from [from] to [to]; the future ends when it
  /// arrives, at once with reduced motion.
  Future<void> orb(
    Offset from,
    Offset to,
    Color color, {
    Duration time = OnixMotion.orb,
  }) {
    if (reduced) {
      return Future.value();
    }
    final orb = _Orb(from, to, color, _now, time);
    _orbs.add(orb);
    _play();
    return orb.arrived.future;
  }

  /// Ends everything that plays; the orbs count as arrived.
  void clear() {
    _particles.clear();
    _floats.clear();
    final flying = [..._orbs];
    _orbs.clear();
    for (final orb in flying) {
      orb.arrived.complete();
    }
    _stop();
    notifyListeners();
  }

  void _play() {
    if (!_ticker.isActive) {
      _base = _now;
      unawaited(_ticker.start());
    }
    notifyListeners();
  }

  void _stop() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    _now = _base + elapsed;
    _particles.removeWhere((p) => _now - p.born >= p.life);
    _floats.removeWhere((f) => f.isOver(_now));
    final there = _orbs.where((orb) => orb.isThere(_now)).toList();
    _orbs.removeWhere(there.contains);
    for (final orb in _orbs) {
      orb.leaveTrail(_now, _trailLength);
    }
    if (_particles.isEmpty && _floats.isEmpty && _orbs.isEmpty) {
      _stop();
    }
    notifyListeners();
    for (final orb in there) {
      orb.arrived.complete();
    }
  }

  /// Draws what plays now.
  void paint(Canvas canvas) {
    for (final particle in _particles) {
      _paintParticle(canvas, particle);
    }
    for (final orb in _orbs) {
      _paintOrb(canvas, orb);
    }
    for (final shown in floatsShown) {
      _paintFloat(canvas, shown);
    }
  }

  void _paintParticle(Canvas canvas, _Particle p) {
    final lived = (_now - p.born).inMicroseconds;
    final seconds = lived / Duration.microsecondsPerSecond;
    final left = (1 - lived / p.life.inMicroseconds).clamp(0.0, 1.0);
    final at =
        p.from +
        p.speed * seconds +
        Offset(0, OnixMotion.gravity * seconds * seconds);
    final paint = Paint()..color = p.color.withValues(alpha: left);
    if (p.isLine) {
      canvas.drawLine(at, at - p.speed * .04, paint..strokeWidth = p.radius);
    } else {
      canvas.drawCircle(at, p.radius * (.6 + .4 * left), paint);
    }
  }

  void _paintOrb(Canvas canvas, _Orb orb) {
    final bright = OnixColors.highlight(orb.color);
    for (final (i, at) in orb.trail.indexed) {
      canvas.drawCircle(
        at,
        5 * (1 - i / (_trailLength + 1)),
        Paint()..color = bright.withValues(alpha: .5 * (1 - i / _trailLength)),
      );
    }
    final at = orb.at(_now);
    final box = Rect.fromCircle(center: at, radius: _orbRadius);
    canvas.drawCircle(
      at,
      _orbRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            OnixColors.ivory,
            bright.withValues(alpha: .9),
            orb.color.withValues(alpha: 0),
          ],
          stops: const [0, .35, 1],
        ).createShader(box),
    );
  }

  void _paintFloat(Canvas canvas, FloatShown shown) {
    final text = TextPainter(
      text: TextSpan(
        text: shown.text,
        style: OnixType.plus.copyWith(
          fontSize: shown.size,
          color: shown.color.withValues(alpha: shown.opacity),
          shadows: [
            for (final shadow in OnixType.plus.shadows!)
              Shadow(
                color: shadow.color.withValues(
                  alpha: shadow.color.a * shown.opacity,
                ),
                offset: shadow.offset,
              ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = text.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    text
      ..paint(canvas, shown.at - Offset(text.width / 2, baseline))
      ..dispose();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

typedef _Particle = ({
  Offset from,
  Offset speed,
  Duration born,
  Duration life,
  double radius,
  Color color,
  bool isLine,
});

class _Float {
  _Float(
    this._from,
    this._text,
    this._size,
    this._color,
    this._born, {
    required bool reduced,
  }) : _life = reduced ? OnixMotion.reducedFloat : OnixMotion.plus,
       _rise = reduced ? 0 : OnixMotion.plusRise;

  final Offset _from;
  final String _text;
  final double _size;
  final Color _color;
  final Duration _born;
  final Duration _life;
  final double _rise;

  bool isOver(Duration now) => now - _born >= _life;

  FloatShown at(Duration now) {
    final p = ((now - _born).inMicroseconds / _life.inMicroseconds).clamp(
      0.0,
      1.0,
    );
    return (
      at: _from.translate(0, -_rise * OnixMotion.easeOutCubic.transform(p)),
      text: _text,
      // It stays whole for 60 % of its time, then fades.
      opacity: p < .6 ? 1 : 1 - (p - .6) / .4,
      size: _size,
      color: _color,
    );
  }
}

class _Orb {
  _Orb(this._from, this._to, this.color, this._born, this._time)
    : _bend = Offset(
        (_from.dx + _to.dx) / 2 + (_from.dx < _to.dx ? -50 : 50),
        math.min(_from.dy, _to.dy) - 30,
      );

  final Offset _from;
  final Offset _to;
  final Offset _bend;
  final Color color;
  final Duration _born;
  final Duration _time;
  final Completer<void> arrived = Completer<void>();

  /// Where it was in the last frames, newest first.
  final List<Offset> trail = [];

  bool isThere(Duration now) => now - _born >= _time;

  void leaveTrail(Duration now, int length) {
    trail.insert(0, at(now));
    if (trail.length > length) {
      trail.removeLast();
    }
  }

  // Along a quadratic curve that leaves upwards, faster and faster.
  Offset at(Duration now) {
    final p = OnixMotion.easeInQuad.transform(
      ((now - _born).inMicroseconds / _time.inMicroseconds).clamp(0.0, 1.0),
    );
    final u = 1 - p;
    return _from * (u * u) + _bend * (2 * u * p) + _to * (p * p);
  }
}

/// Shows [effects] over its parent without taking any touch.
class EffectsLayer extends StatelessWidget {
  /// The layer of [effects].
  const EffectsLayer(this.effects, {super.key});

  /// What it draws.
  final StageEffects effects;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _EffectsPainter(effects),
        size: Size.infinite,
      ),
    ),
  );
}

class _EffectsPainter extends CustomPainter {
  _EffectsPainter(this._effects) : super(repaint: _effects);

  final StageEffects _effects;

  @override
  void paint(Canvas canvas, Size size) => _effects.paint(canvas);

  @override
  bool shouldRepaint(_EffectsPainter old) => old._effects != _effects;
}
