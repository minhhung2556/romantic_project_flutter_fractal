import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics/index.dart';
import '../utils/index.dart';
import '../utils/motion_aware_state.dart';

/// Inspired by [Rainbow Slinky toy](https://en.wikipedia.org/wiki/Slinky)
class SlinkyLoadingIndicator extends StatefulWidget {
  /// Number of colors in the rainbow color list.
  final int colorCount;

  /// Alpha value (0-255) of each color.
  final int colorAlphaValue;

  /// Curve of the animation.
  final Curve curve;

  /// Duration of one animation cycle.
  final Duration duration;

  /// Number of circles drawn in the spiral.
  final int circleCount;

  /// Radius of each circle.
  final double circleRadius;

  /// Radius of the spiral.
  final double spiralRadius;

  /// Angle in degrees where the drawing starts.
  final double startAngle;

  /// Angle increment applied to each step of the spiral.
  final double deltaAlpha;

  /// Radius increment applied to each step of the spiral.
  final double deltaSpiralRadius;

  /// Create a [SlinkyLoadingIndicator].
  ///
  /// [colorCount], [colorAlphaValue] : to create the rainbow color list, see [RomanticColor.rainbowColorList].
  ///
  ///  [curve], [duration] : to custom the animation.
  ///
  ///  The animation stops while a surrounding [MotionGate] is closed, and it
  ///  stops when the system asks for reduced motion if there is no gate.
  ///
  ///  [circleCount], [circleRadius], [spiralRadius], [startAngle], [deltaAlpha], [deltaSpiralRadius] : to draw a Spiral, see [TurtleGraphicsCollection.drawSpiralByRadius]. Try yourself changing these fields to create a new effect.
  const SlinkyLoadingIndicator({
    super.key,
    this.colorCount = 30,
    this.colorAlphaValue = 255,
    this.curve = Curves.bounceIn,
    this.duration = const Duration(seconds: 2),
    this.circleCount = 30,
    this.circleRadius = 40,
    this.spiralRadius = 20,
    this.startAngle = -180,
    this.deltaAlpha = 0.2,
    this.deltaSpiralRadius = 1,
  });

  @override
  State<SlinkyLoadingIndicator> createState() => _SlinkyLoadingIndicatorState();
}

class _SlinkyLoadingIndicatorState extends State<SlinkyLoadingIndicator>
    with
        SingleTickerProviderStateMixin,
        MotionGateAwareState<SlinkyLoadingIndicator>,
        MotionAwareState<SlinkyLoadingIndicator> {
  late List<Paint> _paints;
  late AnimationController _controller;
  late CurveTween _curveTween;
  late TurtleGraphicsPainter _painter;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _painter = TurtleGraphicsPainter(onDrawing: _drawing, repaint: _controller);
    _init();
  }

  void _init() {
    _paints = [
      for (final color in RomanticColor.rainbowColorList(
        widget.colorCount,
        widget.colorAlphaValue,
      ))
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
    ];
    _curveTween = CurveTween(curve: widget.curve);
    _controller.duration = widget.duration;
    onMotionAllowedChanged();
  }

  @override
  void onMotionAllowedChanged() {
    if (motionAllowed) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      // Keep a visible frame: the curve starts at zero, where nothing moves.
      if (_controller.value == 0) _controller.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(SlinkyLoadingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.stop();
    _init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.fromRadius(widget.circleRadius + widget.spiralRadius),
        painter: _painter,
      ),
    );
  }

  void _drawing(TurtleGraphicsPainter painter, Canvas canvas, Size size) {
    painter.moveToPoint(size.center(Offset.zero));
    painter.setAngle(widget.startAngle);
    final acv = _curveTween.transform(_controller.value);
    final height = (1 + acv) * widget.circleRadius;
    var i = 0;
    painter.drawSpiralByRadius(
      radius: widget.spiralRadius,
      alpha: acv * 360 / widget.circleCount,
      count: widget.circleCount,
      deltaRadius: acv * widget.deltaSpiralRadius,
      deltaAlpha: acv * widget.deltaAlpha,
      drawDot: (canvas, size) {
        canvas.drawOval(
          Rect.fromCenter(
            center: painter.currentPoint,
            width: widget.circleRadius * 2,
            height: height,
          ),
          _paints[i++],
        );
        if (i >= _paints.length) {
          i = 0;
        }
      },
      canvas: canvas,
      size: size,
    );
  }
}
