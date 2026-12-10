import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/index.dart';

/// The animation shown by a [FractalOrb].
enum FractalOrbState {
  /// Dots on a golden-angle spiral that slowly rotates (general processing).
  spiral,

  /// Concentric rings that expand and contract (idle, waiting).
  breathing,

  /// A recursive tree that grows and withers (building, branching out).
  branching,

  /// A rose curve that blooms and turns (composing, generating).
  bloom,

  /// Rings that turn in opposite directions (syncing, connecting).
  orbit,

  /// A Lissajous curve that weaves itself (combining sources).
  weaving,
}

/// A small animated orb drawn with fractal-like patterns, for loading and
/// "thinking" states of AI or agent interfaces.
///
/// Pick the animation with [state]. By default the dots follow a rainbow
/// palette; set [color] to use a single color.
class FractalOrb extends StatefulWidget {
  /// The animation to show.
  final FractalOrbState state;

  /// Width and height of the orb.
  final double size;

  /// A single color for the whole orb. When `null`, a rainbow palette is used.
  final Color? color;

  /// Multiplies the speed of the animation.
  final double speed;

  /// Freezes the current frame when `true`.
  final bool paused;

  /// Accessibility label. Defaults to a label that describes [state].
  final String? semanticLabel;

  /// Create a [FractalOrb].
  const FractalOrb({
    super.key,
    this.state = FractalOrbState.spiral,
    this.size = 64,
    this.color,
    this.speed = 1,
    this.paused = false,
    this.semanticLabel,
  }) : assert(size > 0),
       assert(speed >= 0);

  @override
  State<FractalOrb> createState() => _FractalOrbState();
}

class _FractalOrbState extends State<FractalOrb>
    with SingleTickerProviderStateMixin {
  final _phase = ValueNotifier<double>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _reduceMotion = false;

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
    final shouldRun = !widget.paused && !_reduceMotion;
    if (shouldRun && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncTicker();
  }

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
    FractalOrbState.spiral => 'Working',
    FractalOrbState.breathing => 'Waiting',
    FractalOrbState.branching => 'Building',
    FractalOrbState.bloom => 'Generating',
    FractalOrbState.orbit => 'Connecting',
    FractalOrbState.weaving => 'Combining',
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.semanticLabel ?? _label,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: FractalOrbPainter(
              state: widget.state,
              color: widget.color,
              phase: _phase,
            ),
          ),
        ),
      ),
    );
  }
}

/// The painter behind [FractalOrb]. [phase] is the animation time in seconds.
class FractalOrbPainter extends CustomPainter {
  /// The animation to draw.
  final FractalOrbState state;

  /// A single color, or `null` for the rainbow palette.
  final Color? color;

  /// Animation time in seconds.
  final ValueListenable<double> phase;

  static final _rainbow = RomanticColor.rainbowColorList(36);

  /// Create a [FractalOrbPainter].
  FractalOrbPainter({required this.state, required this.phase, this.color})
    : super(repaint: phase);

  Color _dotColor(double fraction, double t) {
    final base =
        color ??
        _rainbow[((fraction * _rainbow.length + t * 4).floor()) %
            _rainbow.length];
    return base;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase.value;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    switch (state) {
      case FractalOrbState.spiral:
        _spiral(canvas, c, r, t);
      case FractalOrbState.breathing:
        _breathing(canvas, c, r, t);
      case FractalOrbState.branching:
        _branching(canvas, c, r, t);
      case FractalOrbState.bloom:
        _bloom(canvas, c, r, t);
      case FractalOrbState.orbit:
        _orbit(canvas, c, r, t);
      case FractalOrbState.weaving:
        _weaving(canvas, c, r, t);
    }
  }

  void _dot(Canvas canvas, Offset p, double radius, Color color) {
    canvas.drawCircle(p, radius, Paint()..color = color);
  }

  void _spiral(Canvas canvas, Offset c, double r, double t) {
    const n = 60;
    const golden = 137.50776405 * math.pi / 180;
    for (var i = 0; i < n; i++) {
      final f = i / n;
      final a = i * golden + t * 0.8;
      final d = r * 0.92 * math.sqrt(f);
      _dot(
        canvas,
        c + Offset(math.cos(a), math.sin(a)) * d,
        r * (0.03 + 0.05 * f),
        _dotColor(f, t),
      );
    }
  }

  void _breathing(Canvas canvas, Offset c, double r, double t) {
    const counts = [10, 16, 24];
    for (var ring = 0; ring < counts.length; ring++) {
      final n = counts[ring];
      final scale = 0.7 + 0.3 * math.sin(t * 1.6 - ring * 0.7);
      final d = r * 0.92 * (ring + 1) / counts.length * scale;
      for (var i = 0; i < n; i++) {
        final a = 2 * math.pi * i / n + ring * 0.4;
        _dot(
          canvas,
          c + Offset(math.cos(a), math.sin(a)) * d,
          r * 0.05 * (0.7 + 0.3 * scale),
          _dotColor(i / n, t),
        );
      }
    }
    _dot(canvas, c, r * 0.06, _dotColor(0, t));
  }

  void _branching(Canvas canvas, Offset c, double r, double t) {
    final grow = 0.75 + 0.25 * math.sin(t * 1.2);
    const arms = 6;
    for (var i = 0; i < arms; i++) {
      final a = 2 * math.pi * i / arms + t * 0.25;
      _branch(canvas, c, a, r * 0.52 * grow, 3, i / arms, t, r);
    }
  }

  void _branch(
    Canvas canvas,
    Offset from,
    double angle,
    double length,
    int depth,
    double fraction,
    double t,
    double r,
  ) {
    final to = from + Offset(math.cos(angle), math.sin(angle)) * length;
    final paint = Paint()
      ..color = _dotColor(fraction, t)
      ..strokeWidth = r * 0.04 * depth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, paint);
    if (depth <= 1) {
      _dot(canvas, to, r * 0.05, paint.color);
      return;
    }
    final spread = 0.5 + 0.15 * math.sin(t * 0.9);
    _branch(
      canvas,
      to,
      angle - spread,
      length * 0.62,
      depth - 1,
      fraction + 0.04,
      t,
      r,
    );
    _branch(
      canvas,
      to,
      angle + spread,
      length * 0.62,
      depth - 1,
      fraction - 0.04,
      t,
      r,
    );
  }

  void _bloom(Canvas canvas, Offset c, double r, double t) {
    const n = 150;
    const k = 5;
    final open = 0.78 + 0.22 * math.sin(t * 1.1);
    for (var i = 0; i < n; i++) {
      final theta = math.pi * i / n * 2;
      final d = r * 0.9 * open * math.cos(k * theta);
      final a = theta + t * 0.4;
      _dot(
        canvas,
        c + Offset(math.cos(a), math.sin(a)) * d,
        r * 0.035,
        _dotColor(i / n, t),
      );
    }
  }

  void _orbit(Canvas canvas, Offset c, double r, double t) {
    const rings = [(0.9, 18, 1.0), (0.62, 12, -1.4), (0.34, 7, 1.9)];
    for (final (radius, n, speed) in rings) {
      for (var i = 0; i < n; i++) {
        final a = 2 * math.pi * i / n + t * speed;
        _dot(
          canvas,
          c + Offset(math.cos(a), math.sin(a)) * (r * radius),
          r * 0.05,
          _dotColor(i / n, t),
        );
      }
    }
  }

  void _weaving(Canvas canvas, Offset c, double r, double t) {
    const n = 90;
    for (var strand = 0; strand < 3; strand++) {
      for (var i = 0; i < n; i++) {
        final u = 2 * math.pi * i / n;
        final x = math.sin(3 * u + t + strand * 2.1);
        final y = math.sin(2 * u + t * 0.7 + strand * 0.9);
        _dot(
          canvas,
          c + Offset(x, y) * (r * 0.88),
          r * 0.025,
          _dotColor((i / n + strand / 3) % 1, t),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant FractalOrbPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.color != color ||
      oldDelegate.phase != phase;
}
