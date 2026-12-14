import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics/index.dart';
import '../utils/index.dart';
import '../utils/motion_aware_state.dart';

/// Inspired by [Chakra Pixel Led light](https://www.google.com/search?q=CHAKRA%20led%20light&tbm=isch&hl=en&tbs=rimg:CdelRn7SdgbUYbIxC7nDHHOc8AEAsgIMCgIIABABOgQIABAB&rlz=1C5CHFA_enVN942VN942&sa=X&ved=0CAIQrnZqFwoTCMC7pefxkPgCFQAAAAAdAAAAABAQ&biw=1792&bih=952)
class ChakraLoadingIndicator extends StatefulWidget {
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

  /// Angle increment applied to each step of the spiral.
  final double deltaAlpha;

  /// Radius increment applied to each step of the spiral.
  final double deltaSpiralRadius;

  /// Create a [ChakraLoadingIndicator].
  ///
  /// [colorCount], [colorAlphaValue] : to create the rainbow color list, see [RomanticColor.rainbowColorList].
  ///
  ///  [curve], [duration] : to custom the animation.
  ///
  ///  The animation stops while a surrounding [MotionGate] is closed, and it
  ///  stops when the system asks for reduced motion if there is no gate.
  ///
  ///  [circleCount], [circleRadius], [spiralRadius], [deltaAlpha], [deltaSpiralRadius] : to draw a Spiral, see [TurtleGraphicsCollection.drawSpiralByRadius]. Try yourself changing these fields to create a new effect.
  const ChakraLoadingIndicator({
    super.key,
    this.colorCount = 30,
    this.colorAlphaValue = 255,
    this.curve = Curves.elasticInOut,
    this.duration = const Duration(seconds: 2),
    this.circleCount = 30,
    this.circleRadius = 40,
    this.spiralRadius = 20,
    this.deltaAlpha = 0.1,
    this.deltaSpiralRadius = 2,
  });

  @override
  State<ChakraLoadingIndicator> createState() => _ChakraLoadingIndicatorState();
}

class _ChakraLoadingIndicatorState extends State<ChakraLoadingIndicator>
    with
        SingleTickerProviderStateMixin,
        MotionGateAwareState<ChakraLoadingIndicator>,
        MotionAwareState<ChakraLoadingIndicator> {
  /// Degrees per second of the slow rotation of the whole spiral.
  static const _rotationSpeed = 60.0;

  final _clock = Stopwatch();
  static const _dotStep = 5.1;

  late List<Paint> _paints;

  /// Dots grouped by color: one draw call per color instead of one per dot.
  late Float32List _points;
  late List<int> _bucketStart;
  late List<int> _bucketFill;
  late AnimationController _controller;
  late CurveTween _tween;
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
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
    ];
    final dotCount = widget.circleCount * (360 ~/ _dotStep);
    final colors = _paints.length;
    _points = Float32List(dotCount * 2);
    _bucketStart = List.filled(colors, 0);
    _bucketFill = List.filled(colors, 0);
    var start = 0;
    for (var b = 0; b < colors; b++) {
      _bucketStart[b] = start;
      start += (dotCount - b + colors - 1) ~/ colors;
    }
    _tween = CurveTween(curve: widget.curve);
    _controller.duration = widget.duration;
    onMotionAllowedChanged();
  }

  @override
  void onMotionAllowedChanged() {
    if (motionAllowed) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
      _clock.start();
    } else {
      _controller.stop();
      _clock.stop();
      // Keep a visible frame: the curve starts at zero, where nothing is drawn.
      if (_controller.value == 0) _controller.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(ChakraLoadingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.stop();
    _init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _drawing(TurtleGraphicsPainter painter, Canvas canvas, Size size) {
    painter.moveToPoint(size.center(Offset.zero));
    final acv = _tween.transform(_controller.value);
    final alpha = 360.0 / widget.circleCount;
    var i = 0;
    final rotation =
        (_clock.elapsedMicroseconds / Duration.microsecondsPerSecond) *
        _rotationSpeed %
        360;
    painter.setAngle(rotation);
    _bucketFill.fillRange(0, _bucketFill.length, 0);
    painter.drawSpiralByRadius(
      alpha: alpha,
      radius: acv * widget.spiralRadius,
      count: widget.circleCount,
      deltaRadius: acv * widget.deltaSpiralRadius,
      deltaAlpha: acv * widget.deltaAlpha,
      drawDot: (canvas, size) {
        painter.drawSpiralByRadius(
          alpha: _dotStep,
          radius: acv * widget.circleRadius,
          count: 360 ~/ _dotStep,
          deltaAlpha: 1,
          deltaRadius: -1,
          drawDot: (canvas, size) {
            final at = (_bucketStart[i] + _bucketFill[i]++) * 2;
            _points[at] = painter.currentPoint.dx;
            _points[at + 1] = painter.currentPoint.dy;
            if (++i >= _paints.length) {
              i = 0;
            }
          },
          canvas: canvas,
          size: size,
        );
      },
      canvas: canvas,
      size: size,
    );
    for (var b = 0; b < _paints.length; b++) {
      if (_bucketFill[b] == 0) continue;
      canvas.drawRawPoints(
        PointMode.points,
        Float32List.sublistView(
          _points,
          _bucketStart[b] * 2,
          (_bucketStart[b] + _bucketFill[b]) * 2,
        ),
        _paints[b],
      );
    }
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
}
