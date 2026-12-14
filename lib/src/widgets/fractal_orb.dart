import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/index.dart';
import '../utils/motion_aware_state.dart';

/// The animation shown by a [FractalOrb].
enum FractalOrbState {
  /// Particles travel along tilted orbital paths (general processing).
  working,

  /// A scan meridian sweeps a dotted globe (search and retrieval).
  searching,

  /// Bands of the globe scramble, then click back into place (reasoning).
  solving,

  /// A waveform rolls through the latitude rings (voice input).
  listening,

  /// Nodes wire themselves together while signals travel along the links
  /// (handshakes, tool calls).
  connecting,

  /// Strands plait around the globe (combining sources).
  weaving,

  /// An undulating dotted ribbon (writing and generation).
  composing,

  /// A face-on ring slowly pulses (idle, waiting).
  breathing,

  /// A ring morphs between a circle, a triangle and a square (structuring).
  shaping,
}

/// A small animated orb made of dots, for loading and "thinking" states of AI
/// or agent interfaces.
///
/// Pick the animation with [state]. Dots are shaded by depth to look like a 3D
/// object. By default the ink follows the theme brightness; set [color] to use
/// your own color, or [rainbow] to color the dots with a rainbow palette.
///
/// The animation stops while a surrounding [MotionGate] is closed (app in the
/// background, reduced motion or a manual switch), which saves battery. Without
/// a gate it stops when the system asks for reduced motion.
class FractalOrb extends StatefulWidget {
  /// The animation to show.
  final FractalOrbState state;

  /// Width and height of the orb.
  final double size;

  /// The color of the dots. When `null`, a light ink is used on dark themes
  /// and a dark ink on light themes.
  final Color? color;

  /// Colors the dots with a rainbow palette. [color] is ignored when `true`.
  final bool rainbow;

  /// Multiplies the speed of the animation.
  final double speed;

  /// Freezes the current frame when `true`.
  final bool paused;

  /// Accessibility label. Defaults to a label that describes [state].
  final String? semanticLabel;

  /// Create a [FractalOrb].
  const FractalOrb({
    super.key,
    this.state = FractalOrbState.working,
    this.size = 64,
    this.color,
    this.rainbow = false,
    this.speed = 1,
    this.paused = false,
    this.semanticLabel,
  }) : assert(size > 0),
       assert(speed >= 0);

  @override
  State<FractalOrb> createState() => _FractalOrbState();
}

class _FractalOrbState extends State<FractalOrb>
    with
        SingleTickerProviderStateMixin,
        MotionGateAwareState<FractalOrb>,
        MotionAwareState<FractalOrb> {
  final _phase = ValueNotifier<double>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _syncTicker();
  }

  void _onTick(Duration elapsed) {
    final dt =
        (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    _phase.value += dt * widget.speed;
  }

  void _syncTicker() {
    final shouldRun = !widget.paused && motionAllowed;
    if (shouldRun && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void onMotionAllowedChanged() => _syncTicker();

  @override
  void didUpdateWidget(FractalOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    super.dispose();
  }

  String get _label => switch (widget.state) {
    FractalOrbState.working => 'Working',
    FractalOrbState.searching => 'Searching',
    FractalOrbState.solving => 'Solving',
    FractalOrbState.listening => 'Listening',
    FractalOrbState.connecting => 'Connecting',
    FractalOrbState.weaving => 'Weaving',
    FractalOrbState.composing => 'Composing',
    FractalOrbState.breathing => 'Thinking',
    FractalOrbState.shaping => 'Shaping',
  };

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink =
        widget.color ??
        (dark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B));
    return Semantics(
      image: true,
      label: widget.semanticLabel ?? _label,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: FractalOrbPainter(
              state: widget.state,
              color: ink,
              rainbow: widget.rainbow,
              phase: _phase,
            ),
          ),
        ),
      ),
    );
  }
}

/// One dot of an orb: a position in the unit sphere, a relative size, a
/// brightness boost and a position (0..1) in the rainbow palette.
class _Dot {
  final double x, y, z, size, boost, hue;
  const _Dot(
    this.x,
    this.y,
    this.z, {
    this.size = 1,
    this.boost = 0,
    this.hue = 0,
  });
}

/// The painter behind [FractalOrb]. [phase] is the animation time in seconds.
class FractalOrbPainter extends CustomPainter {
  /// The animation to draw.
  final FractalOrbState state;

  /// The color of the dots.
  final Color color;

  /// Colors the dots with a rainbow palette instead of [color].
  final bool rainbow;

  /// Animation time in seconds.
  final ValueListenable<double> phase;

  static final _rainbow = RomanticColor.rainbowColorList(36);

  /// Create a [FractalOrbPainter].
  FractalOrbPainter({
    required this.state,
    required this.phase,
    this.color = const Color(0xFFFAFAFA),
    this.rainbow = false,
  }) : super(repaint: phase);

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase.value;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.94;
    final dots = <_Dot>[];
    final links = <(_Dot, _Dot)>[];
    var dotScale = 1.0;
    switch (state) {
      case FractalOrbState.working:
        _working(dots, t);
      case FractalOrbState.searching:
        _searching(dots, t);
        dotScale = 1.1;
      case FractalOrbState.solving:
        _solving(dots, t);
        dotScale = 1.3;
      case FractalOrbState.listening:
        _listening(dots, t);
      case FractalOrbState.connecting:
        _connecting(dots, links, t);
        dotScale = 1.4;
      case FractalOrbState.weaving:
        _weaving(dots, t);
        dotScale = 1.2;
      case FractalOrbState.composing:
        _composing(dots, t);
        dotScale = 0.9;
      case FractalOrbState.breathing:
        _breathing(dots, t);
        dotScale = 1.5;
      case FractalOrbState.shaping:
        _shaping(dots, t);
        dotScale = 1.4;
    }
    final base = math.max(0.55, r * 0.035 * dotScale);
    Offset project(_Dot d) => c + Offset(d.x, d.y) * r;
    double depth(_Dot d) => ((d.z + 1) / 2).clamp(0.0, 1.0);

    if (links.isNotEmpty) {
      final line = Paint()..strokeWidth = math.max(0.4, r * 0.012);
      for (final (a, b) in links) {
        final d = (depth(a) + depth(b)) / 2;
        line.color = color.withValues(alpha: 0.12 + 0.35 * d);
        canvas.drawLine(project(a), project(b), line);
      }
    }
    final paint = Paint();
    for (final d in dots) {
      final k = depth(d);
      final alpha = (0.18 + 0.82 * k + d.boost).clamp(0.0, 1.0);
      final ink = rainbow
          ? _rainbow[((d.hue * _rainbow.length).floor()) % _rainbow.length]
          : color;
      paint.color = ink.withValues(alpha: alpha * (rainbow ? 1 : color.a));
      canvas.drawCircle(project(d), base * d.size * (0.5 + 0.5 * k), paint);
    }
  }

  // ---- helpers -----------------------------------------------------------

  static double _hash(int a, int b) {
    final v = math.sin(a * 127.1 + b * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  static double _ease(double x) {
    final k = x.clamp(0.0, 1.0);
    return k * k * (3 - 2 * k);
  }

  /// Rotates (x, y, z) around the Y axis by [a], then around the X axis by [b].
  static _Dot _rot(
    double x,
    double y,
    double z,
    double a,
    double b, {
    double size = 1,
    double boost = 0,
    double hue = 0,
  }) {
    final x1 = x * math.cos(a) + z * math.sin(a);
    final z1 = -x * math.sin(a) + z * math.cos(a);
    final y2 = y * math.cos(b) - z1 * math.sin(b);
    final z2 = y * math.sin(b) + z1 * math.cos(b);
    return _Dot(x1, y2, z2, size: size, boost: boost, hue: hue);
  }

  /// Visits the dots of a latitude-ring globe: [rings] rings, with a number of
  /// dots per ring proportional to its circumference.
  static void _globe(
    int rings,
    int perRing,
    void Function(int ring, double lat, double lon, double f) visit,
  ) {
    for (var i = 0; i < rings; i++) {
      final lat = -math.pi / 2 + math.pi * (i + 0.5) / rings;
      final n = math.max(3, (perRing * math.cos(lat)).round());
      for (var j = 0; j < n; j++) {
        visit(i, lat, 2 * math.pi * j / n, (i * 7 + j) / (rings * perRing));
      }
    }
  }

  static (double, double, double) _sph(
    double lat,
    double lon, [
    double r = 1,
  ]) => (
    r * math.cos(lat) * math.cos(lon),
    r * math.sin(lat),
    r * math.cos(lat) * math.sin(lon),
  );

  // ---- states ------------------------------------------------------------

  void _working(List<_Dot> out, double t) {
    const n = 72;
    for (var i = 0; i < n; i++) {
      final tiltA = _hash(i, 1) * math.pi * 2;
      final tiltB = (_hash(i, 2) - 0.5) * math.pi;
      final speed = 0.6 + _hash(i, 3) * 1.1;
      final radius = 0.35 + 0.6 * _hash(i, 4);
      final a = _hash(i, 5) * math.pi * 2 + t * speed;
      out.add(
        _rot(
          math.cos(a) * radius,
          0,
          math.sin(a) * radius,
          tiltA,
          tiltB,
          size: 0.55 + 0.9 * _hash(i, 6),
          hue: i / n,
        ),
      );
    }
  }

  void _searching(List<_Dot> out, double t) {
    final spin = t * 0.5;
    final scan = (t * 1.8) % (2 * math.pi);
    _globe(9, 16, (ring, lat, lon, f) {
      var diff = (lon - scan).abs() % (2 * math.pi);
      if (diff > math.pi) diff = 2 * math.pi - diff;
      final hit = math.max(0.0, 1 - diff / 0.55);
      final (x, y, z) = _sph(lat, lon);
      out.add(
        _rot(x, y, z, spin, 0.35, size: 0.7 + hit, boost: hit * 0.5, hue: f),
      );
    });
  }

  void _solving(List<_Dot> out, double t) {
    const cycle = 3.2;
    final index = (t / cycle).floor();
    final e = _ease(((t / cycle) - index) / 0.6);
    _globe(8, 18, (ring, lat, lon, f) {
      final scramble = (_hash(ring, index) - 0.5) * 2 * math.pi;
      final (x, y, z) = _sph(lat, lon + scramble * (1 - e) + 0.2 * t);
      out.add(_rot(x, y, z, 0, 0.35, size: 0.8 + 0.4 * (1 - e), hue: f));
    });
  }

  void _listening(List<_Dot> out, double t) {
    _globe(11, 16, (ring, lat, lon, f) {
      final wave = math.sin(lat * 4.5 - t * 4);
      final (x, y, z) = _sph(lat, lon, (1 + 0.2 * wave) * 0.88);
      out.add(
        _rot(x, y, z, t * 0.3, 0.3, size: 0.7 + 0.35 * wave.abs(), hue: f),
      );
    });
  }

  static const _nodeCount = 14;

  /// Node positions on a sphere and the nearest-neighbor links. They never
  /// change, so they are computed once.
  static final _network = _buildNetwork();

  static ({List<(double, double, double)> nodes, List<(int, int)> links})
  _buildNetwork() {
    const n = _nodeCount;
    const golden = 2.399963;
    final raw = <(double, double, double)>[];
    for (var i = 0; i < n; i++) {
      final y = 1 - 2 * (i + 0.5) / n;
      final rr = math.sqrt(1 - y * y);
      final a = i * golden;
      raw.add((math.cos(a) * rr * 0.88, y * 0.88, math.sin(a) * rr * 0.88));
    }
    final seen = <int>{};
    final links = <(int, int)>[];
    for (var i = 0; i < n; i++) {
      final near = <(double, int)>[];
      for (var j = 0; j < n; j++) {
        if (j == i) continue;
        final dx = raw[i].$1 - raw[j].$1;
        final dy = raw[i].$2 - raw[j].$2;
        final dz = raw[i].$3 - raw[j].$3;
        near.add((dx * dx + dy * dy + dz * dz, j));
      }
      near.sort((a, b) => a.$1.compareTo(b.$1));
      for (final (_, j) in near.take(2)) {
        if (seen.add(math.min(i, j) * n + math.max(i, j))) links.add((i, j));
      }
    }
    return (nodes: raw, links: links);
  }

  void _connecting(List<_Dot> out, List<(_Dot, _Dot)> links, double t) {
    const n = _nodeCount;
    final raw = _network.nodes;
    final nodes = [
      for (var i = 0; i < n; i++)
        _rot(
          raw[i].$1,
          raw[i].$2,
          raw[i].$3,
          t * 0.4,
          0.4,
          size: 1.1,
          hue: i / n,
        ),
    ];
    out.addAll(nodes);
    for (final (i, j) in _network.links) {
      final a = nodes[i], b = nodes[j];
      links.add((a, b));
      final u = (t * 0.55 + _hash(i, j)) % 1;
      out.add(
        _Dot(
          a.x + (b.x - a.x) * u,
          a.y + (b.y - a.y) * u,
          a.z + (b.z - a.z) * u,
          size: 0.55,
          boost: 0.4,
          hue: (i + j) / (2 * n),
        ),
      );
    }
  }

  void _weaving(List<_Dot> out, double t) {
    const strands = 8;
    const per = 18;
    for (var s = 0; s < strands; s++) {
      for (var i = 0; i < per; i++) {
        final lat = -math.pi / 2 + math.pi * (i + 0.5) / per;
        final twist = 0.7 * math.sin(lat * 2 + t * 1.6 + s * 0.8);
        final lon = 2 * math.pi * s / strands + twist + t * 0.35;
        final (x, y, z) = _sph(lat, lon, 0.9);
        out.add(_rot(x, y, z, 0, 0.25, size: 0.9, hue: s / strands));
      }
    }
  }

  void _composing(List<_Dot> out, double t) {
    const rows = 14;
    const per = 24;
    for (var i = 0; i < rows; i++) {
      final y = -0.75 + 1.5 * i / (rows - 1);
      final radius = 0.62 + 0.28 * math.sin(y * 3.2 + t * 2.1);
      final shift = 0.3 * math.sin(t + i * 0.5);
      for (var j = 0; j < per; j++) {
        final a = 2 * math.pi * j / per + shift;
        out.add(
          _rot(
            math.cos(a) * radius,
            y,
            math.sin(a) * radius,
            t * 0.35,
            0.75,
            size: 0.8,
            hue: i / rows,
          ),
        );
      }
    }
  }

  void _breathing(List<_Dot> out, double t) {
    const n = 30;
    final radius = 0.76 + 0.14 * math.sin(t * 1.4);
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * i / n + t * 0.15;
      out.add(
        _rot(
          math.cos(a) * radius,
          math.sin(a) * radius,
          0,
          0.25 * math.sin(t * 0.7),
          0.25 * math.cos(t * 0.5),
          size: 0.9 + 0.2 * math.sin(t * 1.4 + a),
          hue: i / n,
        ),
      );
    }
  }

  void _shaping(List<_Dot> out, double t) {
    const n = 54;
    const sides = [0, 3, 4]; // 0 is a circle
    const hold = 2.0;
    final step = (t / hold).floor();
    final mix = _ease(((t / hold) - step) / 0.45);
    final from = sides[step % sides.length];
    final to = sides[(step + 1) % sides.length];

    double radiusAt(int count, double a) {
      if (count == 0) return 0.85;
      final seg = 2 * math.pi / count;
      final local = (a % seg) - seg / 2;
      return 0.85 * math.cos(math.pi / count) / math.cos(local);
    }

    final spin = t * 0.25;
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * i / n;
      final r = radiusAt(from, a) * (1 - mix) + radiusAt(to, a) * mix;
      out.add(
        _rot(
          math.cos(a) * r,
          math.sin(a) * r,
          0,
          0.5 * math.sin(spin),
          0.3 * math.cos(spin),
          hue: i / n,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant FractalOrbPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.color != color ||
      oldDelegate.rainbow != rainbow ||
      oldDelegate.phase != phase;
}
