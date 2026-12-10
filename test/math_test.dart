import 'dart:math' as math;

import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('math utils', () {
    test('degree and radian conversions are inverse of each other', () {
      expect(kDegToRad, closeTo(math.pi / 180, 1e-12));
      expect(kRadToDeg, closeTo(180 / math.pi, 1e-12));
      expect(toRad(180), closeTo(math.pi, 1e-12));
      expect(toDegree(math.pi), closeTo(180, 1e-12));
      expect(toDegree(toRad(42.5)), closeTo(42.5, 1e-9));
    });

    test('abs returns the positive value', () {
      expect(abs(-3.5), 3.5);
      expect(abs(3.5), 3.5);
      expect(abs(0), 0);
    });

    test('factorial', () {
      expect(factorial(0), 1);
      expect(factorial(1), 1);
      expect(factorial(2), 2);
      expect(factorial(3), 6);
      expect(factorial(5), 120);
      expect(factorial(10), 3628800);
    });
  });
}
