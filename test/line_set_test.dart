import 'dart:math' as math;

import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('timesTable has one segment per point on the unit circle', () {
    final set = LineSet.timesTable(modulus: 120, multiplier: 2);
    expect(set.length, 120);
    for (var i = 0; i < set.segments.length; i += 2) {
      final x = set.segments[i], y = set.segments[i + 1];
      expect(math.sqrt(x * x + y * y), closeTo(1, 1e-5));
    }
  });

  test('timesTable rejects bad modulus', () {
    expect(() => LineSet.timesTable(modulus: 1), throwsArgumentError);
  });

  test('cardioid reaches x = -2 and x = 0.25', () {
    final b = LineSet.cardioid(samples: 1440).bounds;
    expect(b.left, closeTo(-2, 1e-3));
    expect(b.right, closeTo(0.25, 1e-3));
  });

  test('astroid fits in a square of side 8', () {
    final b = LineSet.hypocycloid(cusps: 4).bounds;
    expect(b.left, closeTo(-4, 1e-3));
    expect(b.right, closeTo(4, 1e-3));
    expect(b.top, closeTo(-4, 1e-3));
    expect(b.bottom, closeTo(4, 1e-3));
  });

  test('spirograph closes after inner / gcd turns', () {
    final set = LineSet.spirograph(outer: 8, inner: 6, samplesPerTurn: 100);
    expect(set.length, 300);
    final s = set.segments;
    expect(s[0], closeTo(s[s.length - 2], 1e-3));
    expect(s[1], closeTo(s[s.length - 1], 1e-3));
  });

  test('curve factories reject bad input', () {
    expect(() => LineSet.epicycloid(cusps: 0), throwsArgumentError);
    expect(() => LineSet.hypocycloid(cusps: 2), throwsArgumentError);
    expect(() => LineSet.spirograph(outer: 3, inner: 3), throwsArgumentError);
    expect(() => LineSet.rose(numerator: 0), throwsArgumentError);
  });

  test('pythagoras tree holds 4 segments per square', () {
    expect(LineSet.pythagorasTree(depth: 5).length, 4 * 63);
    expect(() => LineSet.pythagorasTree(angle: 90), throwsArgumentError);
  });

  test('pythagoras tree stays above its base and keeps its squares square', () {
    final set = LineSet.pythagorasTree(depth: 6);
    expect(set.bounds.top, closeTo(0, 1e-5));
    // The first square: its four sides are 1 long.
    for (var i = 0; i < 4; i++) {
      final s = set.segments;
      final dx = s[i * 4 + 2] - s[i * 4], dy = s[i * 4 + 3] - s[i * 4 + 1];
      expect(math.sqrt(dx * dx + dy * dy), closeTo(1, 1e-5));
    }
  });

  test('H tree holds 2^depth - 1 bars', () {
    expect(LineSet.hTree(depth: 6).length, 63);
  });

  test('Takagi curve is 0.5 at x = 0.5 and 0 at the ends', () {
    final s = LineSet.takagi(terms: 20, samples: 1024).segments;
    expect(s[1], closeTo(0, 1e-6));
    // Segment 511 ends at x = 0.5.
    expect(s[511 * 4 + 3], closeTo(0.5, 1e-4));
  });

  test('lemniscate spans x from -1 to 1 and cycloid is 2 tall', () {
    final l = LineSet.lemniscate().bounds;
    expect(l.left, closeTo(-1, 1e-3));
    expect(l.right, closeTo(1, 1e-3));
    final c = LineSet.cycloid(arches: 1).bounds;
    expect(c.bottom - c.top, closeTo(2, 1e-3));
  });

  test('archimedean spiral grows outward', () {
    final s = LineSet.archimedeanSpiral(turns: 3).segments;
    double r(int i) => math.sqrt(s[i] * s[i] + s[i + 1] * s[i + 1]);
    expect(r(s.length - 4), greaterThan(r(40)));
  });

  test('maurer rose has 360 segments', () {
    expect(LineSet.maurerRose().length, 360);
    expect(() => LineSet.maurerRose(step: 0), throwsArgumentError);
  });

  test('every new curve has finite coordinates', () {
    final sets = [
      LineSet.epitrochoid(),
      LineSet.cycloid(),
      LineSet.archimedeanSpiral(),
      LineSet.logarithmicSpiral(),
      LineSet.involute(),
      LineSet.lemniscate(),
      LineSet.butterfly(),
      LineSet.superformula(m: 5, n1: 0.5, n2: 0.5, n3: 0.5),
      LineSet.maurerRose(),
      LineSet.harmonograph(),
    ];
    for (final set in sets) {
      expect(set.length, greaterThan(0));
      expect(set.segments.every((v) => v.isFinite), isTrue);
    }
  });

  testWidgets('FractalLines draws every kind of set', (tester) async {
    final sets = [
      LineSet.timesTable(),
      LineSet.cardioid(),
      LineSet.limacon(),
      LineSet.nephroid(),
      LineSet.epicycloid(),
      LineSet.spirograph(),
      LineSet.rose(),
      LineSet.lissajous(),
    ];
    for (final set in sets) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FractalLines(lines: set)),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FractalLines(
              lines: set,
              rainbow: true,
              drawDuration: Duration.zero,
            ),
          ),
        ),
      );
    }
    expect(tester.takeException(), isNull);
  });
}
