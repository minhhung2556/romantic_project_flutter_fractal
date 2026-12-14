import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

/// The line segments produced by [LSystem.build].
///
/// Coordinates use a y-up system, like a math plot. Flip the y axis when you
/// draw them on a canvas (the `FractalCurve` widget does this for you).
class LSystemGeometry {
  /// Segments packed as `x1, y1, x2, y2` for each segment.
  final Float32List segments;

  /// The smallest rectangle that contains every segment end point.
  final Rect bounds;

  /// Creates a geometry from packed [segments] and their [bounds].
  const LSystemGeometry(this.segments, this.bounds);

  /// The number of segments.
  int get segmentCount => segments.length ~/ 4;
}

/// A Lindenmayer system rendered with turtle rules.
///
/// Symbols found in [rules] are rewritten on every iteration. The result is
/// read by a turtle that starts at the origin and faces [startAngle]:
///
/// - any symbol in [drawSymbols] (default `F`) moves forward and draws;
/// - any symbol in [moveSymbols] (default `f`) moves forward without drawing;
/// - `+` turns left by [angle] degrees and `-` turns right by [angle];
/// - `[` saves the turtle state and `]` restores it;
/// - every other symbol (such as `X` or `Y`) only takes part in rewriting.
class LSystem {
  /// The starting string.
  final String axiom;

  /// Rewriting rules. A symbol without a rule stays unchanged.
  final Map<String, String> rules;

  /// The turn angle in degrees.
  final double angle;

  /// The direction the turtle faces at the start, in degrees counter clockwise
  /// from the positive x axis.
  final double startAngle;

  /// Symbols that draw a line while moving forward.
  final String drawSymbols;

  /// Symbols that move forward without drawing.
  final String moveSymbols;

  /// The longest string [expand] may build. Guards against runaway growth.
  static const int maxSymbols = 600000;

  /// Creates an L-system.
  const LSystem({
    required this.axiom,
    required this.rules,
    required this.angle,
    this.startAngle = 0,
    this.drawSymbols = 'F',
    this.moveSymbols = 'f',
  });

  /// Koch curve.
  static const koch = LSystem(axiom: 'F', rules: {'F': 'F+F-F-F+F'}, angle: 90);

  /// Koch snowflake.
  static const kochSnowflake = LSystem(
    axiom: 'F++F++F',
    rules: {'F': 'F+F--F+F'},
    angle: 60,
  );

  /// Minkowski sausage, a closed curve of dimension 1.5.
  static const minkowskiSausage = LSystem(
    axiom: 'F+F+F+F',
    rules: {'F': 'F+F-F-FF+F+F-F'},
    angle: 90,
  );

  /// Koch anti-snowflake: the snowflake with its bumps pointing inward.
  static const kochAntiSnowflake = LSystem(
    axiom: 'F--F--F',
    rules: {'F': 'F+F--F+F'},
    angle: 60,
  );

  /// Quadratic Koch island, a closed curve with square bumps and dents.
  static const quadraticKochIsland = LSystem(
    axiom: 'F+F+F+F',
    rules: {'F': 'F-F+F+FF-F-F+F'},
    angle: 90,
  );

  /// Terdragon curve, a dragon made of 120 degree turns.
  static const terdragon = LSystem(
    axiom: 'F',
    rules: {'F': 'F+F-F'},
    angle: 120,
  );

  /// Moore curve, the closed loop form of the Hilbert curve.
  static const moore = LSystem(
    axiom: 'LFL+F+LFL',
    rules: {'L': '-RF+LFL+FR-', 'R': '+LF-RFR-FL+'},
    angle: 90,
  );

  /// Sierpinski square curve, a closed space filling curve.
  static const sierpinskiCurve = LSystem(
    axiom: 'F+XF+F+XF',
    rules: {'X': 'XF-F+F-XF+F+XF-F+F-X'},
    angle: 90,
  );

  /// Levy C curve.
  static const levyC = LSystem(axiom: 'F', rules: {'F': '+F--F+'}, angle: 45);

  /// Heighway dragon curve.
  static const dragon = LSystem(
    axiom: 'FX',
    rules: {'X': 'X+YF+', 'Y': '-FX-Y'},
    angle: 90,
  );

  /// Sierpinski triangle.
  static const sierpinskiTriangle = LSystem(
    axiom: 'F-G-G',
    rules: {'F': 'F-G+F+G-F', 'G': 'GG'},
    angle: 120,
    drawSymbols: 'FG',
  );

  /// Sierpinski arrowhead curve.
  static const sierpinskiArrowhead = LSystem(
    axiom: 'A',
    rules: {'A': 'B-A-B', 'B': 'A+B+A'},
    angle: 60,
    drawSymbols: 'AB',
  );

  /// Gosper curve (flowsnake).
  static const gosper = LSystem(
    axiom: 'A',
    rules: {'A': 'A-B--B+A++AA+B-', 'B': '+A-BB--B-A++A+B'},
    angle: 60,
    drawSymbols: 'AB',
  );

  /// Hilbert space filling curve.
  static const hilbert = LSystem(
    axiom: 'A',
    rules: {'A': '-BF+AFA+FB-', 'B': '+AF-BFB-FA+'},
    angle: 90,
  );

  /// Peano space filling curve.
  static const peano = LSystem(
    axiom: 'X',
    rules: {'X': 'XFYFX+F+YFXFY-F-XFYFX', 'Y': 'YFXFY-F-XFYFX+F+YFXFY'},
    angle: 90,
  );

  /// Fractal plant.
  static const plant = LSystem(
    axiom: 'X',
    rules: {'X': 'F+[[X]-X]-F[-FX]+X', 'F': 'FF'},
    angle: 25,
    startAngle: 90,
  );

  /// Rewrites [axiom] [iterations] times.
  ///
  /// Throws an [ArgumentError] when [iterations] is negative or when the
  /// result would be longer than [maxSymbols].
  String expand(int iterations) {
    if (iterations < 0) {
      throw ArgumentError.value(iterations, 'iterations', 'Must not be < 0');
    }
    var current = axiom;
    for (var i = 0; i < iterations; i++) {
      var length = 0;
      for (var c = 0; c < current.length; c++) {
        final symbol = current[c];
        length += rules[symbol]?.length ?? 1;
        if (length > maxSymbols) {
          throw ArgumentError.value(
            iterations,
            'iterations',
            'Expansion passes $maxSymbols symbols at iteration ${i + 1}',
          );
        }
      }
      final next = StringBuffer();
      for (var c = 0; c < current.length; c++) {
        final symbol = current[c];
        next.write(rules[symbol] ?? symbol);
      }
      current = next.toString();
    }
    return current;
  }

  /// Estimates how many symbols [expand] produces after [iterations], without
  /// building the text. Use it to decide whether [build] belongs off the UI
  /// thread. The count is exact up to four times [maxSymbols]; above that it
  /// is a lower bound.
  int estimateSymbols(int iterations) {
    var counts = <String, int>{};
    for (final symbol in axiom.split('')) {
      counts[symbol] = (counts[symbol] ?? 0) + 1;
    }
    for (var i = 0; i < iterations; i++) {
      final next = <String, int>{};
      counts.forEach((symbol, n) {
        final replacement = rules[symbol] ?? symbol;
        for (final r in replacement.split('')) {
          next[r] = (next[r] ?? 0) + n;
        }
      });
      counts = next;
      var total = 0;
      for (final n in counts.values) {
        total += n;
      }
      // Stop early: the caller only compares against a threshold or the limit.
      if (total > maxSymbols * 4) return total;
    }
    var total = 0;
    for (final n in counts.values) {
      total += n;
    }
    return total;
  }

  /// Expands [iterations] times and runs the turtle over the result.
  LSystemGeometry build(int iterations) {
    final text = expand(iterations);
    var drawCount = 0;
    for (var i = 0; i < text.length; i++) {
      if (drawSymbols.contains(text[i])) drawCount++;
    }
    final segments = Float32List(drawCount * 4);
    final step = angle * math.pi / 180;
    var heading = startAngle * math.pi / 180;
    var x = 0.0;
    var y = 0.0;
    var written = 0;
    var minX = 0.0, maxX = 0.0, minY = 0.0, maxY = 0.0;
    final stack = <List<double>>[];

    for (var i = 0; i < text.length; i++) {
      final symbol = text[i];
      if (drawSymbols.contains(symbol) || moveSymbols.contains(symbol)) {
        final nx = x + math.cos(heading);
        final ny = y + math.sin(heading);
        if (drawSymbols.contains(symbol)) {
          segments[written++] = x;
          segments[written++] = y;
          segments[written++] = nx;
          segments[written++] = ny;
        }
        x = nx;
        y = ny;
        minX = math.min(minX, x);
        maxX = math.max(maxX, x);
        minY = math.min(minY, y);
        maxY = math.max(maxY, y);
      } else if (symbol == '+') {
        heading += step;
      } else if (symbol == '-') {
        heading -= step;
      } else if (symbol == '[') {
        stack.add([x, y, heading]);
      } else if (symbol == ']' && stack.isNotEmpty) {
        final saved = stack.removeLast();
        x = saved[0];
        y = saved[1];
        heading = saved[2];
      }
    }
    return LSystemGeometry(segments, Rect.fromLTRB(minX, minY, maxX, maxY));
  }
}
