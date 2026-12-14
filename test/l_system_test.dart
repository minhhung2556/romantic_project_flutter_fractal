import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';

int _count(String text, String symbol) => symbol.allMatches(text).length;

void main() {
  group('LSystem.expand', () {
    test('returns the axiom at zero iterations', () {
      expect(LSystem.dragon.expand(0), 'FX');
    });

    test('rewrites symbols and keeps those without a rule', () {
      const system = LSystem(
        axiom: 'A',
        rules: {'A': 'AB', 'B': 'A'},
        angle: 90,
      );
      expect(
        system.expand(4),
        'ABAAB'
        'ABA',
      );
    });

    test('rejects negative iterations', () {
      expect(() => LSystem.koch.expand(-1), throwsArgumentError);
    });

    test('rejects growth past the symbol limit', () {
      expect(() => LSystem.koch.expand(20), throwsArgumentError);
    });
  });

  group('LSystem.build', () {
    test('Hilbert curve visits 4^n points with 4^n - 1 segments', () {
      for (var n = 1; n <= 5; n++) {
        final geometry = LSystem.hilbert.build(n);
        final count = 1 << (2 * n);
        expect(geometry.segmentCount, count - 1);
      }
    });

    test('Peano curve has 9^n - 1 segments and visits distinct points', () {
      for (var n = 1; n <= 3; n++) {
        final geometry = LSystem.peano.build(n);
        var total = 1;
        for (var i = 0; i < n * 2; i++) {
          total *= 3;
        }
        expect(geometry.segmentCount, total - 1);
        final seen = <String>{};
        final s = geometry.segments;
        String key(double x, double y) => '${x.round()},${y.round()}';
        seen.add(key(s[0], s[1]));
        for (var i = 0; i < s.length; i += 4) {
          seen.add(key(s[i + 2], s[i + 3]));
        }
        expect(seen.length, total);
      }
    });

    test('Koch snowflake draws 3 * 4^n segments', () {
      for (var n = 0; n <= 4; n++) {
        var expected = 3;
        for (var i = 0; i < n; i++) {
          expected *= 4;
        }
        expect(LSystem.kochSnowflake.build(n).segmentCount, expected);
      }
    });

    test('Koch snowflake closes on its start point', () {
      final s = LSystem.kochSnowflake.build(3).segments;
      expect(s[s.length - 2], closeTo(s[0], 1e-3));
      expect(s[s.length - 1], closeTo(s[1], 1e-3));
    });

    test('Sierpinski triangle draws 3^(n+1) segments', () {
      // Axiom F-G-G has 3 drawing symbols; F rule has 3 F + 2 G, G doubles.
      final geometry = LSystem.sierpinskiTriangle.build(1);
      expect(
        geometry.segmentCount,
        _count(LSystem.sierpinskiTriangle.expand(1), 'F') +
            _count(LSystem.sierpinskiTriangle.expand(1), 'G'),
      );
    });

    test('brackets restore the turtle', () {
      const system = LSystem(axiom: 'F[+F]F', rules: {}, angle: 90);
      final s = system.build(0).segments;
      // The third segment starts where the first one ended.
      expect(s[8], closeTo(s[2], 1e-6));
      expect(s[9], closeTo(s[3], 1e-6));
    });

    test('move symbols advance without drawing', () {
      const system = LSystem(axiom: 'FfF', rules: {}, angle: 90);
      final geometry = system.build(0);
      expect(geometry.segmentCount, 2);
      expect(geometry.segments[4], closeTo(2, 1e-6));
    });

    test('the plant grows upwards', () {
      final b = LSystem.plant.build(4).bounds;
      expect(b.top, 0);
      expect(b.bottom, greaterThan(b.width));
    });
  });

  test('estimateSymbols matches the expanded length', () {
    for (final (system, n) in [
      (LSystem.hilbert, 4),
      (LSystem.dragon, 9),
      (LSystem.plant, 4),
      (LSystem.kochSnowflake, 3),
      (LSystem.gosper, 3),
    ]) {
      expect(system.estimateSymbols(n), system.expand(n).length);
    }
  });
}
