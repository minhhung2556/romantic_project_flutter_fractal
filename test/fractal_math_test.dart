import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  extraFractalTests();
  variantFractalTests();
  group('Ifs', () {
    test('the fern stays inside its known bounds', () {
      final b = Ifs.fern.generate(points: 20000).bounds;
      expect(b.left, greaterThan(-3));
      expect(b.right, lessThan(3));
      expect(b.top, greaterThanOrEqualTo(0));
      expect(b.bottom, lessThan(10.5));
      expect(b.bottom, greaterThan(9));
    });

    test('the same seed gives the same points', () {
      final a = Ifs.fern.generate(points: 500, seed: 7).points;
      final b = Ifs.fern.generate(points: 500, seed: 7).points;
      final c = Ifs.fern.generate(points: 500, seed: 8).points;
      expect(a, b);
      expect(a, isNot(c));
    });

    test('the Sierpinski triangle fills the unit box', () {
      final b = Ifs.sierpinskiTriangle.generate(points: 20000).bounds;
      expect(b.left, closeTo(0, 0.01));
      expect(b.right, closeTo(1, 0.01));
      expect(b.bottom, closeTo(1, 0.01));
    });

    test('the carpet has no points in its central hole', () {
      final cloud = Ifs.sierpinskiCarpet.generate(points: 20000);
      final p = cloud.points;
      for (var i = 0; i < p.length; i += 2) {
        final inHole =
            p[i] > 1 / 3 + 1e-4 &&
            p[i] < 2 / 3 - 1e-4 &&
            p[i + 1] > 1 / 3 + 1e-4 &&
            p[i + 1] < 2 / 3 - 1e-4;
        expect(inHole, isFalse);
      }
    });

    test('rejects a bad point count', () {
      expect(() => Ifs.fern.generate(points: 0), throwsArgumentError);
    });
  });

  group('StrangeAttractor', () {
    test('every preset stays finite and bounded', () {
      for (final attractor in [
        StrangeAttractor.henon,
        StrangeAttractor.clifford,
        StrangeAttractor.deJong,
        StrangeAttractor.ikeda,
        StrangeAttractor.lorenz,
      ]) {
        final cloud = attractor.generate(points: 5000);
        expect(cloud.length, 5000);
        expect(cloud.bounds.width, greaterThan(0));
        expect(cloud.points.every((v) => v.isFinite), isTrue);
      }
    });

    test('the Henon attractor matches its known extent', () {
      final b = StrangeAttractor.henon.generate(points: 20000).bounds;
      expect(b.left, closeTo(-1.28, 0.05));
      expect(b.right, closeTo(1.27, 0.05));
    });

    test('the Lorenz attractor shows two wings in x', () {
      final b = StrangeAttractor.lorenz.generate(points: 20000).bounds;
      expect(b.left, lessThan(-10));
      expect(b.bottom, greaterThan(40));
    });

    test('diverging parameters throw', () {
      expect(
        () => const StrangeAttractor(AttractorKind.henon, [
          5,
          0.3,
        ]).generate(points: 5000),
        throwsStateError,
      );
    });
  });

  group('BlockSet', () {
    test('the carpet has 8^n squares of side 3^-n', () {
      for (var n = 0; n <= 4; n++) {
        final set = BlockSet.sierpinskiCarpet(n);
        expect(set.length, math.pow(8, n));
        expect(set.rects[2] - set.rects[0], closeTo(math.pow(3, -n), 1e-6));
      }
    });

    test('the carpet covers (8/9)^n of the area', () {
      const n = 3;
      final set = BlockSet.sierpinskiCarpet(n);
      final side = math.pow(3, -n).toDouble();
      expect(set.length * side * side, closeTo(math.pow(8 / 9, n), 1e-5));
    });

    test('the Vicsek fractal has 5^n squares', () {
      expect(BlockSet.vicsek(3).length, 125);
    });

    test('the Cantor set has 2^(n+1) - 1 bars and removes middle thirds', () {
      final set = BlockSet.cantor(3);
      expect(set.length, 15);
      // Row 1 holds the two outer thirds.
      expect(set.rects[4], 0);
      expect(set.rects[6], closeTo(1 / 3, 1e-6));
      expect(set.rects[8], closeTo(2 / 3, 1e-6));
      expect(set.rects[10], 1);
    });

    test('rejects a level that builds too many blocks', () {
      expect(() => BlockSet.sierpinskiCarpet(7), throwsArgumentError);
      expect(() => BlockSet.cantor(15), throwsArgumentError);
    });
  });

  group('PointCloud.phyllotaxis', () {
    test('places seed n at radius sqrt(n)', () {
      final p = PointCloud.phyllotaxis(100).points;
      expect(
        math.sqrt(p[2 * 50] * p[2 * 50] + p[2 * 50 + 1] * p[2 * 50 + 1]),
        closeTo(math.sqrt(50), 1e-3),
      );
      expect(PointCloud.phyllotaxis(100).length, 100);
    });
  });

  group('EscapeTimeFractal', () {
    EscapeTimeFractal f(EscapeTimeType t) => EscapeTimeFractal(t);

    List<int> pixel(EscapeTimeFractal fractal, double x, double y) {
      final bytes = fractal.render(
        width: 1,
        height: 1,
        centerX: x,
        centerY: y,
        viewWidth: 1e-9,
      );
      return bytes.toList();
    }

    test('the origin is inside the Mandelbrot set (black)', () {
      expect(pixel(f(EscapeTimeType.mandelbrot), 0, 0), [0, 0, 0, 255]);
    });

    test('c = 1 escapes the Mandelbrot set (colored)', () {
      final px = pixel(f(EscapeTimeType.mandelbrot), 1, 0);
      expect(px.take(3).any((v) => v > 0), isTrue);
    });

    test('c = -1 (period 2 bulb) is inside the Mandelbrot set', () {
      expect(pixel(f(EscapeTimeType.mandelbrot), -1, 0), [0, 0, 0, 255]);
    });

    test('Newton colors the three roots differently', () {
      final fractal = f(EscapeTimeType.newton);
      final a = pixel(fractal, 1.0, 0.1);
      final b = pixel(fractal, -0.5, 0.9);
      final c = pixel(fractal, -0.5, -0.9);
      expect(
        {
          a.take(3).toString(),
          b.take(3).toString(),
          c.take(3).toString(),
        }.length,
        3,
      );
    });

    test('every type renders an image of the requested size', () {
      for (final type in EscapeTimeType.values) {
        final fractal = f(type);
        final (cx, cy, w) = fractal.defaultView;
        final bytes = fractal.render(
          width: 32,
          height: 24,
          centerX: cx,
          centerY: cy,
          viewWidth: w,
        );
        expect(bytes.length, 32 * 24 * 4);
        expect(bytes.any((v) => v != 0 && v != 255), isTrue, reason: '$type');
      }
    });

    test('rejects an empty view', () {
      expect(
        () => f(EscapeTimeType.julia)
            .render(width: 0, height: 1, centerX: 0, centerY: 0, viewWidth: 1),
        throwsArgumentError,
      );
    });
  });
}

void extraFractalTests() {
  group('Pascal triangle and new escape time sets', () {
    test('Pascal triangle mod 2 matches the Sierpinski count', () {
      // Row r has 2^popcount(r) odd entries: rows 0..7 give 27.
      expect(BlockSet.pascalTriangle(8).length, 27);
      expect(() => BlockSet.pascalTriangle(0), throwsArgumentError);
      expect(() => BlockSet.pascalTriangle(4, modulus: 1), throwsArgumentError);
    });

    test('Minkowski sausage expands', () {
      final g = LSystem.minkowskiSausage.build(2);
      expect(g.segments.isNotEmpty, isTrue);
    });

    test('every new escape time set renders colored and black pixels', () {
      for (final type in [
        EscapeTimeType.multibrot,
        EscapeTimeType.phoenix,
        EscapeTimeType.celtic,
        EscapeTimeType.lyapunov,
      ]) {
        final f = EscapeTimeFractal(type, maxIterations: 80);
        final (cx, cy, w) = f.defaultView;
        final px = f.render(
          width: 48,
          height: 48,
          centerX: cx,
          centerY: cy,
          viewWidth: w,
        );
        var colored = 0, dark = 0;
        for (var i = 0; i < px.length; i += 4) {
          if (px[i] + px[i + 1] + px[i + 2] == 0) {
            dark++;
          } else {
            colored++;
          }
        }
        expect(colored, greaterThan(0), reason: '$type has no colored pixel');
        expect(dark, greaterThan(0), reason: '$type has no black pixel');
      }
    });
  });
}

void variantFractalTests() {
  group('Circle packings and variants', () {
    test('the Apollonian gasket stays inside the outer circle', () {
      for (final symmetric in [false, true]) {
        final set = LineSet.apollonianGasket(depth: 4, symmetric: symmetric);
        final s = set.segments;
        for (var i = 0; i < s.length; i += 2) {
          expect(s[i] * s[i] + s[i + 1] * s[i + 1], lessThan(1.0001));
        }
        expect(set.bounds.left, closeTo(-1, 1e-3));
        expect(set.bounds.right, closeTo(1, 1e-3));
      }
      expect(
        LineSet.apollonianGasket(depth: 5).length,
        greaterThan(LineSet.apollonianGasket(depth: 3).length),
      );
      expect(
        LineSet.apollonianGasket(symmetric: true).segments,
        isNot(LineSet.apollonianGasket().segments),
      );
      expect(() => LineSet.apollonianGasket(depth: 0), throwsArgumentError);
      expect(() => LineSet.apollonianGasket(depth: 8), throwsArgumentError);
      expect(() => LineSet.apollonianGasket(minRadius: 0), throwsArgumentError);
    });

    test('the deepest gasket fits the segment limit', () {
      expect(
        LineSet.apollonianGasket(depth: 7, minRadius: 0.001).length,
        lessThanOrEqualTo(LineSet.maxSegments),
      );
    });

    test('Ford circles rest on the line and stay inside their bounds', () {
      final set = LineSet.fordCircles(maxDenominator: 20);
      expect(set.bounds.top, closeTo(0, 1e-6));
      expect(set.bounds.bottom, closeTo(1, 1e-3));
      expect(set.bounds.left, closeTo(-0.5, 1e-3));
      expect(set.bounds.right, closeTo(1.5, 1e-3));
      expect(
        LineSet.fordCircles(baseline: false, maxDenominator: 2).length,
        lessThan(LineSet.fordCircles(maxDenominator: 2).length),
      );
      expect(() => LineSet.fordCircles(maxDenominator: 1), throwsArgumentError);
      expect(
        () => LineSet.fordCircles(maxDenominator: 151),
        throwsArgumentError,
      );
    });

    test('the Farey diagram grows with its order and stays above the line', () {
      final a = LineSet.fareyDiagram(order: 3);
      final b = LineSet.fareyDiagram(order: 8);
      expect(b.length, greaterThan(a.length));
      expect(b.bounds.left, closeTo(0, 1e-3));
      expect(b.bounds.right, closeTo(1, 1e-3));
      expect(b.bounds.top, greaterThanOrEqualTo(-1e-6));
      expect(() => LineSet.fareyDiagram(order: 0), throwsArgumentError);
    });
  });

  group('Variants of the existing fractals', () {
    test('block variants have the expected counts', () {
      expect(BlockSet.vicsekCross(2).length, 25);
      expect(BlockSet.cantorDust(3).length, 64);
    });

    test('the new L-system presets expand', () {
      for (final system in [
        LSystem.kochAntiSnowflake,
        LSystem.quadraticKochIsland,
        LSystem.terdragon,
        LSystem.moore,
        LSystem.sierpinskiCurve,
      ]) {
        expect(system.build(3).segments.isNotEmpty, isTrue);
      }
    });

    test('multicorn and magnet render colored and black pixels', () {
      for (final type in [EscapeTimeType.multicorn, EscapeTimeType.magnet]) {
        final f = EscapeTimeFractal(type, maxIterations: 60);
        final (cx, cy, w) = f.defaultView;
        final px = f.render(
          width: 48,
          height: 48,
          centerX: cx,
          centerY: cy,
          viewWidth: w,
        );
        var colored = 0, dark = 0;
        for (var i = 0; i < px.length; i += 4) {
          if (px[i] + px[i + 1] + px[i + 2] == 0) {
            dark++;
          } else {
            colored++;
          }
        }
        expect(colored, greaterThan(0), reason: '$type has no colored pixels');
        expect(dark, greaterThan(0), reason: '$type has no black pixels');
      }
    });

    test('the Lyapunov sequence changes the picture', () {
      Uint8List draw(String seq) => EscapeTimeFractal(
        EscapeTimeType.lyapunov,
        maxIterations: 60,
        lyapunovSequence: seq,
      ).render(width: 32, height: 32, centerX: 3, centerY: 3, viewWidth: 2);
      expect(draw('AB'), isNot(draw('AAB')));
    });
  });
}
