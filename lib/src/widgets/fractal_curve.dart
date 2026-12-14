import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics/l_system.dart';
import '../utils/motion_aware_state.dart';

/// Draws an [LSystem] such as a Hilbert curve, a dragon curve or a fractal
/// plant, scaled to fit the available space.
///
/// The curve draws itself over [drawDuration]. The animation stops while a
/// surrounding [MotionGate] is closed, and a finished curve is shown when the
/// system asks for reduced motion. Set [drawDuration] to [Duration.zero] to
/// show the finished curve at once.
class FractalCurve extends StatefulWidget {
  /// The system to draw.
  final LSystem system;

  /// How many times the rules are applied. See [LSystem.expand] for limits.
  final int iterations;

  /// Width and height of the drawing area.
  final double size;

  /// The line color. When `null`, the ink follows the theme brightness.
  final Color? color;

  /// Colors the curve with a rainbow gradient. [color] is ignored when `true`.
  final bool rainbow;

  /// The line width in logical pixels.
  final double strokeWidth;

  /// How long the curve takes to draw itself.
  final Duration drawDuration;

  /// Accessibility label.
  final String? semanticLabel;

  /// Create a [FractalCurve].
  const FractalCurve({
    super.key,
    required this.system,
    this.iterations = 4,
    this.size = 240,
    this.color,
    this.rainbow = false,
    this.strokeWidth = 1.5,
    this.drawDuration = const Duration(seconds: 2),
    this.semanticLabel,
  }) : assert(size > 0),
       assert(iterations >= 0),
       assert(strokeWidth > 0);

  @override
  State<FractalCurve> createState() => _FractalCurveState();
}

LSystemGeometry _buildEntry((LSystem, int) args) => args.$1.build(args.$2);

class _FractalCurveState extends State<FractalCurve>
    with
        SingleTickerProviderStateMixin,
        MotionGateAwareState<FractalCurve>,
        MotionAwareState<FractalCurve> {
  late final AnimationController _controller;
  LSystemGeometry? _geometry;
  int _generation = 0;

  /// Curves with more symbols than this are built in a background isolate so a
  /// slider or a first frame never blocks the UI thread.
  static const _backgroundThreshold = 100000;

  void _buildGeometry() {
    final system = widget.system;
    final iterations = widget.iterations;
    final generation = ++_generation;
    final estimate = system.estimateSymbols(iterations);
    // Above the limit the build throws, and it must do so synchronously.
    if (estimate <= _backgroundThreshold || estimate > LSystem.maxSymbols) {
      _geometry = system.build(iterations);
      return;
    }
    compute(_buildEntry, (system, iterations)).then((geometry) {
      if (!mounted || generation != _generation) return;
      setState(() => _geometry = geometry);
      _restart();
    });
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _buildGeometry();
    _restart();
  }

  @override
  void didUpdateWidget(FractalCurve old) {
    super.didUpdateWidget(old);
    if (old.system != widget.system || old.iterations != widget.iterations) {
      _buildGeometry();
      _restart();
    } else if (old.drawDuration != widget.drawDuration) {
      _restart();
    }
  }

  void _restart() {
    _controller.stop();
    if (widget.drawDuration == Duration.zero || !motionAllowed) {
      _controller.value = 1;
    } else {
      _controller.duration = widget.drawDuration;
      _controller.forward(from: 0);
    }
  }

  @override
  void onMotionAllowedChanged() {
    if (!motionAllowed) {
      _controller.stop();
      // A closed gate keeps the progress so the drawing can resume. Reduced
      // motion never resumes, so it shows the finished curve.
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _controller.value = 1;
      }
    } else if (_controller.value < 1 && !_controller.isAnimating) {
      _controller.duration = widget.drawDuration;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color =
        widget.color ??
        (Theme.brightnessOf(context) == Brightness.dark
            ? const Color(0xFFEDEDED)
            : const Color(0xFF1B1B1B));
    return Semantics(
      label: widget.semanticLabel ?? 'Fractal curve',
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          // While a large curve is built in the background, the previous
          // curve stays on screen, or nothing on the first build.
          child: _geometry == null
              ? null
              : CustomPaint(
                  painter: FractalCurvePainter(
                    geometry: _geometry!,
                    progress: _controller,
                    color: color,
                    rainbow: widget.rainbow,
                    strokeWidth: widget.strokeWidth,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Paints an [LSystemGeometry] fitted into the canvas, with the first part
/// drawn according to [progress].
class FractalCurvePainter extends CustomPainter {
  /// The curve to paint.
  final LSystemGeometry geometry;

  /// A value from 0 to 1: the share of segments that is drawn.
  final Animation<double> progress;

  /// The line color, used when [rainbow] is `false`.
  final Color color;

  /// Colors the curve with a rainbow gradient.
  final bool rainbow;

  /// The line width in logical pixels.
  final double strokeWidth;

  final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  Size? _fittedFor;
  Float32List? _fitted;

  /// Creates a painter.
  FractalCurvePainter({
    required this.geometry,
    required this.progress,
    required this.color,
    this.rainbow = false,
    this.strokeWidth = 1.5,
  }) : super(repaint: progress);

  Float32List _fit(Size size) {
    if (_fitted != null && _fittedFor == size) return _fitted!;
    final src = geometry.segments;
    final out = Float32List(src.length);
    final b = geometry.bounds;
    final w = b.width <= 0 ? 1.0 : b.width;
    final h = b.height <= 0 ? 1.0 : b.height;
    const pad = 4.0;
    final scale = ((size.width - 2 * pad) / w) < ((size.height - 2 * pad) / h)
        ? (size.width - 2 * pad) / w
        : (size.height - 2 * pad) / h;
    final dx = (size.width - w * scale) / 2 - b.left * scale;
    // The geometry is y-up, a canvas is y-down.
    final dy = (size.height - h * scale) / 2 + b.bottom * scale;
    for (var i = 0; i < src.length; i += 2) {
      out[i] = src[i] * scale + dx;
      out[i + 1] = dy - src[i + 1] * scale;
    }
    _fitted = out;
    _fittedFor = size;
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final points = _fit(size);
    final total = geometry.segmentCount;
    final count = (total * progress.value.clamp(0.0, 1.0)).ceil();
    if (count == 0) return;
    _paint.strokeWidth = strokeWidth;
    if (rainbow) {
      _paint.shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        const [
          Color(0xFFFF4D4D),
          Color(0xFFFFB84D),
          Color(0xFFFFEE4D),
          Color(0xFF4DFF88),
          Color(0xFF4DB8FF),
          Color(0xFFB84DFF),
        ],
        const [0, 0.2, 0.4, 0.6, 0.8, 1],
      );
    } else {
      _paint
        ..shader = null
        ..color = color;
    }
    canvas.drawRawPoints(
      ui.PointMode.lines,
      Float32List.sublistView(points, 0, count * 4),
      _paint,
    );
  }

  @override
  bool shouldRepaint(FractalCurvePainter old) =>
      old.geometry != geometry ||
      old.color != color ||
      old.rainbow != rainbow ||
      old.strokeWidth != strokeWidth;
}
