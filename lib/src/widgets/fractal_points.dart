import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics/point_cloud.dart';
import '../utils/motion_aware_state.dart';

/// Draws a [PointCloud] (an [Ifs] fern, a strange attractor, a sunflower
/// spiral) scaled to fit, with one draw call.
///
/// The points appear over [drawDuration]. The animation stops while a
/// surrounding [MotionGate] is closed, and the finished picture is shown when
/// the system asks for reduced motion. Set [drawDuration] to [Duration.zero]
/// to show every point at once.
class FractalPoints extends StatefulWidget {
  /// The points to draw.
  final PointCloud cloud;

  /// Width and height of the drawing area.
  final double size;

  /// The point color. When `null`, the ink follows the theme brightness.
  final Color? color;

  /// Colors the points with a rainbow gradient. [color] is ignored when `true`.
  final bool rainbow;

  /// The diameter of one point in logical pixels.
  final double pointSize;

  /// How long the points take to appear.
  final Duration drawDuration;

  /// Accessibility label.
  final String? semanticLabel;

  /// Create a [FractalPoints].
  const FractalPoints({
    super.key,
    required this.cloud,
    this.size = 240,
    this.color,
    this.rainbow = false,
    this.pointSize = 1.2,
    this.drawDuration = const Duration(seconds: 2),
    this.semanticLabel,
  }) : assert(size > 0),
       assert(pointSize > 0);

  @override
  State<FractalPoints> createState() => _FractalPointsState();
}

class _FractalPointsState extends State<FractalPoints>
    with
        SingleTickerProviderStateMixin,
        MotionGateAwareState<FractalPoints>,
        MotionAwareState<FractalPoints> {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _restart();
  }

  @override
  void didUpdateWidget(FractalPoints old) {
    super.didUpdateWidget(old);
    if (old.cloud != widget.cloud || old.drawDuration != widget.drawDuration) {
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
      // motion never resumes, so it shows the finished picture.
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
      label: widget.semanticLabel ?? 'Fractal points',
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: FractalPointsPainter(
              cloud: widget.cloud,
              progress: _controller,
              color: color,
              rainbow: widget.rainbow,
              pointSize: widget.pointSize,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a [PointCloud] fitted into the canvas, with the first part drawn
/// according to [progress].
class FractalPointsPainter extends CustomPainter {
  /// The points to paint.
  final PointCloud cloud;

  /// A value from 0 to 1: the share of points that is drawn.
  final Animation<double> progress;

  /// The point color, used when [rainbow] is `false`.
  final Color color;

  /// Colors the points with a rainbow gradient.
  final bool rainbow;

  /// The diameter of one point in logical pixels.
  final double pointSize;

  final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  Size? _fittedFor;
  Float32List? _fitted;

  /// Creates a painter.
  FractalPointsPainter({
    required this.cloud,
    required this.progress,
    required this.color,
    this.rainbow = false,
    this.pointSize = 1.2,
  }) : super(repaint: progress);

  Float32List _fit(Size size) {
    if (_fitted != null && _fittedFor == size) return _fitted!;
    final src = cloud.points;
    final out = Float32List(src.length);
    final b = cloud.bounds;
    final w = b.width <= 0 ? 1.0 : b.width;
    final h = b.height <= 0 ? 1.0 : b.height;
    const pad = 4.0;
    final sx = (size.width - 2 * pad) / w;
    final sy = (size.height - 2 * pad) / h;
    final scale = sx < sy ? sx : sy;
    final dx = (size.width - w * scale) / 2 - b.left * scale;
    // The cloud is y-up, a canvas is y-down.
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
    final count = (cloud.length * progress.value.clamp(0.0, 1.0)).ceil();
    if (count == 0) return;
    _paint.strokeWidth = pointSize;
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
      ui.PointMode.points,
      Float32List.sublistView(points, 0, count * 2),
      _paint,
    );
  }

  @override
  bool shouldRepaint(FractalPointsPainter old) =>
      old.cloud != cloud ||
      old.color != color ||
      old.rainbow != rainbow ||
      old.pointSize != pointSize;
}
