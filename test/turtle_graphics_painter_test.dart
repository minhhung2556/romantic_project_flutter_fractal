// ignore_for_file: deprecated_member_use
import 'dart:ui' as ui;

import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TurtleGraphicsPainter _painter([
  void Function(TurtleGraphicsPainter, Canvas, Size)? onDrawing,
]) => TurtleGraphicsPainter(onDrawing: onDrawing ?? (_, _, _) {});

Canvas _canvas() => Canvas(ui.PictureRecorder());

void main() {
  group('TurtleGraphicsPainter state', () {
    test('starts at the origin facing angle zero', () {
      final p = _painter();
      expect(p.currentPoint, Offset.zero);
      expect(p.currentAngle, 0);
    });

    test('moveTo and moveToPoint set the current point', () {
      final p = _painter()..moveTo(3, 4);
      expect(p.currentPoint, const Offset(3, 4));
      p.moveToPoint(const Offset(-1, 2));
      expect(p.currentPoint, const Offset(-1, 2));
    });

    test('angles are given in degrees', () {
      final p = _painter()..setAngle(90);
      expect(p.currentAngle, closeTo(toRad(90), 1e-12));
      p.turnRight(90);
      expect(p.currentAngle, closeTo(toRad(180), 1e-12));
      p.turnLeft(180);
      expect(p.currentAngle, closeTo(0, 1e-12));
    });

    test('forward and backward move along the current angle', () {
      final p = _painter()..moveTo(10, 10);
      p.forward(5);
      expect(p.currentPoint.dx, closeTo(15, 1e-9));
      expect(p.currentPoint.dy, closeTo(10, 1e-9));
      p.setAngle(90);
      p.forward(5);
      expect(p.currentPoint.dx, closeTo(15, 1e-9));
      expect(p.currentPoint.dy, closeTo(15, 1e-9));
      p.backward(10);
      expect(p.currentPoint.dy, closeTo(5, 1e-9));
    });

    test('drawing lines moves the current point to the end of the line', () {
      final p = _painter();
      final canvas = _canvas();
      final paint = Paint();
      p.drawLineTo(canvas, paint, 4, 3);
      expect(p.currentPoint, const Offset(4, 3));
      p.drawRelativeLineTo(canvas, paint, 1, 1);
      expect(p.currentPoint, const Offset(5, 4));
      p.setAngle(0);
      p.drawLineForward(canvas, paint, 10);
      expect(p.currentPoint.dx, closeTo(15, 1e-9));
      p.drawLineBackward(canvas, paint, 10);
      expect(p.currentPoint.dx, closeTo(5, 1e-9));
    });

    test('pointTo and resetTemporaryPoint restore the real point', () {
      final p = _painter()..moveTo(1, 1);
      p.pointTo(9, 9);
      expect(p.currentPoint, const Offset(9, 9));
      p.resetTemporaryPoint();
      expect(p.currentPoint, const Offset(1, 1));
      // A second reset does nothing.
      p.resetTemporaryPoint();
      expect(p.currentPoint, const Offset(1, 1));
    });
  });

  group('TurtleGraphicsPainter painting', () {
    test('paint delegates to onDrawing', () {
      var calls = 0;
      Size? received;
      final p = _painter((painter, canvas, size) {
        calls++;
        received = size;
      });
      p.paint(_canvas(), const Size(100, 50));
      expect(calls, 1);
      expect(received, const Size(100, 50));
    });

    test('shouldRepaint is always true', () {
      final p = _painter();
      expect(p.shouldRepaint(_painter()), isTrue);
    });
  });

  group('TurtleGraphicsCollection', () {
    const size = Size(200, 200);

    test('drawSpiralByRadius draws one dot per step', () {
      final p = _painter()..moveToPoint(size.center(Offset.zero));
      var dots = 0;
      p.drawSpiralByRadius(
        canvas: _canvas(),
        size: size,
        alpha: 10,
        deltaAlpha: 1,
        radius: 5,
        deltaRadius: 1,
        count: 12,
        drawDot: (canvas, size) => dots++,
      );
      expect(dots, 12);
      // The spiral restores the starting point at the end.
      expect(p.currentPoint, size.center(Offset.zero));
    });

    test('recursive curves call lineForward for every segment', () {
      var segments = 0;
      void line(TurtleGraphicsPainter p, Canvas c, Size s, double a) {
        segments++;
        p.drawLineForward(c, Paint(), a);
      }

      final canvas = _canvas();
      _painter().drawCCurve(
        a: 50,
        N: 4,
        canvas: canvas,
        size: size,
        lineForward: line,
      );
      expect(segments, 8);

      segments = 0;
      _painter().drawDragonCurve(
        a: 50,
        N: 4,
        canvas: canvas,
        size: size,
        lineForward: line,
      );
      expect(segments, greaterThan(0));

      segments = 0;
      _painter().drawKochCurve(
        a: 60,
        N: 3,
        alpha: 60,
        canvas: canvas,
        size: size,
        lineForward: line,
      );
      expect(segments, greaterThan(0));

      segments = 0;
      _painter().drawSierpinskiTriangle(
        p: const Offset(100, 150),
        a: 100,
        theta: 0,
        N: 3,
        canvas: canvas,
        size: size,
        lineForward: line,
      );
      expect(segments, greaterThan(0));

      segments = 0;
      _painter().drawTree2Branches(
        canvas: canvas,
        size: size,
        lineForward: line,
      );
      expect(segments, greaterThan(0));
    });
  });

  group('limits and state', () {
    test('recursive curves reject a depth that would freeze a frame', () {
      void line(TurtleGraphicsPainter p, Canvas c, Size s, double a) {}
      expect(
        () => _painter().drawDragonCurve(
          a: 100,
          N: 40,
          canvas: _canvas(),
          size: const Size(200, 200),
          lineForward: line,
        ),
        throwsArgumentError,
      );
      expect(
        () => _painter().drawKochCurve(
          a: 100,
          N: 30,
          alpha: 60,
          canvas: _canvas(),
          size: const Size(200, 200),
          lineForward: line,
        ),
        throwsArgumentError,
      );
    });

    test('save and restore return to the saved point and angle', () {
      final p = _painter()
        ..moveTo(10, 20)
        ..setAngle(30)
        ..save()
        ..forward(50)
        ..turnRight(90);
      p.restore();
      expect(p.currentPoint, const Offset(10, 20));
      expect(p.currentAngle, closeTo(30 * kDegToRad, 1e-12));
      // Restoring with nothing saved changes nothing.
      p.restore();
      expect(p.currentPoint, const Offset(10, 20));
    });
  });
}
