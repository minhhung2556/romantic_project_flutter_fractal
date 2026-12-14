import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics/line_set.dart';
import '../utils/motion_aware_state.dart';

/// Draws a [LineSet] (a times table circle, a cardioid, a spirograph) scaled
/// to fit, with one draw call.
///
/// The segments appear over [drawDuration]. The animation stops while a
/// surrounding [MotionGate] is closed, and the finished picture is shown when
/// the system asks for reduced motion. Set [drawDuration] to [Duration.zero]
/// to show every segment at once.
class FractalLines extends StatefulWidget {
  /// The segments to draw.
  final LineSet lines;

  /// Width and height of the drawing area.
  final double size;

  /// The line color. When `null`, the ink follows the theme brightness.
  final Color? color;

  /// Colors the lines with a rainbow gradient. [color] is ignored when `true`.
  final bool rainbow;

  /// The line width in logical pixels.
  final double strokeWidth;

  /// How long the segments take to appear.
  final Duration drawDuration;

  /// Accessibility label.
  final String? semanticLabel;

  /// Create a [FractalLines].
  const FractalLines({
    super.key,
    required this.lines,
    this.size = 240,
    this.color,
    this.rainbow = false,
    this.strokeWidth = 0.8,
    this.drawDuration = const Duration(seconds: 2),
    this.semanticLabel,
  }) : assert(size > 0),
       assert(strokeWidth > 0);

  @override
  State<FractalLines> createState() => _FractalLinesState();
}

class _FractalLinesState extends State<FractalLines>
    with
        SingleTickerProviderStateMixin,
        MotionGateAwareState<FractalLines>,
        MotionAwareState<FractalLines> {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _restart();
  }

  @override
  void didUpdateWidget(FractalLines old) {
    super.didUpdateWidget(old);
    if (old.lines != widget.lines || old.drawDuration != widget.drawDuration) {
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
      label: widget.semanticLabel ?? 'Fractal lines',
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: FractalLinesPainter(
              lines: widget.lines,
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

/// Paints a [LineSet] fitted into the canvas, with the first part drawn
/// according to [progress].
class FractalLinesPainter extends CustomPainter {
  /// The segments to paint.
  final LineSet lines;

  /// A value from 0 to 1: the share of segments that is drawn.
  final Animation<double> progress;

  /// The line color, used when [rainbow] is `false`.
  final Color color;

  /// Colors the lines with a rainbow gradient.
  final bool rainbow;

  /// The line width in logical pixels.
  final double strokeWidth;

  final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  Size? _fittedFor;
  Float32List? _fitted;

  /// Creates a painter.
  FractalLinesPainter({
    required this.lines,
    required this.progress,
    required this.color,
    this.rainbow = false,
    this.strokeWidth = 0.8,
  }) : super(repaint: progress);

  Float32List _fit(Size size) {
    if (_fitted != null && _fittedFor == size) return _fitted!;
    final src = lines.segments;
    final out = Float32List(src.length);
    final b = lines.bounds;
    final w = b.width <= 0 ? 1.0 : b.width;
    final h = b.height <= 0 ? 1.0 : b.height;
    const pad = 4.0;
    final sx = (size.width - 2 * pad) / w;
    final sy = (size.height - 2 * pad) / h;
    final scale = sx < sy ? sx : sy;
    final dx = (size.width - w * scale) / 2 - b.left * scale;
    // The set is y-up, a canvas is y-down.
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
    final pts = _fit(size);
    final count = (lines.length * progress.value.clamp(0.0, 1.0)).ceil();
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
      Float32List.sublistView(pts, 0, count * 4),
      _paint,
    );
  }

  @override
  bool shouldRepaint(FractalLinesPainter old) =>
      old.lines != lines ||
      old.color != color ||
      old.rainbow != rainbow ||
      old.strokeWidth != strokeWidth;
}
