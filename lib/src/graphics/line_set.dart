import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

/// A set of line segments packed as `x1, y1, x2, y2`, with their bounds.
///
/// Holds the circle based drawings: the times table circle (a cardioid when
/// the multiplier is 2, a nephroid when it is 3), and curves such as the
/// cardioid, epicycloid, hypocycloid, spirograph, rose and Lissajous figure.
/// Coordinates use a y-up system. [FractalLines] flips the y axis for you.
class LineSet {
  /// The most segments a set may hold.
  static const int maxSegments = 200000;

  /// Segments packed as `x1, y1, x2, y2` for each segment.
  final Float32List segments;

  /// The smallest rectangle that contains every segment end.
  final Rect bounds;

  /// Creates a set from packed [segments] and their [bounds].
  const LineSet(this.segments, this.bounds);

  /// The number of segments.
  int get length => segments.length ~/ 4;

  /// Creates a set by joining consecutive points of a packed `x, y` list.
  /// When [closed] is `true`, the last point joins the first.
  factory LineSet.polyline(Float32List points, {bool closed = false}) {
    final n = points.length ~/ 2;
    if (n < 2) return LineSet(Float32List(0), Rect.zero);
    final count = closed ? n : n - 1;
    if (count > maxSegments) {
      throw ArgumentError.value(n, 'points', 'Too many points');
    }
    final out = Float32List(count * 4);
    for (var i = 0; i < count; i++) {
      final j = (i + 1) % n;
      out[i * 4] = points[i * 2];
      out[i * 4 + 1] = points[i * 2 + 1];
      out[i * 4 + 2] = points[j * 2];
      out[i * 4 + 3] = points[j * 2 + 1];
    }
    return LineSet._measured(out);
  }

  /// Samples the curve `(x(t), y(t))` for `t` from [from] to [to] with
  /// [samples] segments.
  factory LineSet.parametric(
    (double, double) Function(double t) curve, {
    double from = 0,
    double to = 2 * math.pi,
    int samples = 720,
  }) {
    if (samples < 1 || samples > maxSegments) {
      throw ArgumentError.value(
        samples,
        'samples',
        'Must be in 1..$maxSegments',
      );
    }
    final pts = Float32List((samples + 1) * 2);
    for (var i = 0; i <= samples; i++) {
      final (x, y) = curve(from + (to - from) * i / samples);
      pts[i * 2] = x;
      pts[i * 2 + 1] = y;
    }
    return LineSet.polyline(pts);
  }

  /// The times table circle: [modulus] points on a circle, and a line from
  /// point `i` to point `i * multiplier`.
  ///
  /// A multiplier of 2 draws a cardioid and 3 draws a nephroid. In general
  /// the envelope has `multiplier - 1` cusps. A fractional multiplier gives
  /// the in between shapes.
  factory LineSet.timesTable({int modulus = 200, double multiplier = 2}) {
    if (modulus < 2 || modulus > maxSegments) {
      throw ArgumentError.value(
        modulus,
        'modulus',
        'Must be in 2..$maxSegments',
      );
    }
    final out = Float32List(modulus * 4);
    final step = 2 * math.pi / modulus;
    for (var i = 0; i < modulus; i++) {
      final a = i * step;
      final b = (i * multiplier) * step;
      out[i * 4] = math.cos(a);
      out[i * 4 + 1] = math.sin(a);
      out[i * 4 + 2] = math.cos(b);
      out[i * 4 + 3] = math.sin(b);
    }
    return LineSet._measured(out);
  }

  /// The cardioid `r = 1 - cos t`.
  factory LineSet.cardioid({int samples = 720}) => LineSet.parametric((t) {
    final r = 1 - math.cos(t);
    return (r * math.cos(t), r * math.sin(t));
  }, samples: samples);

  /// The limacon `r = 1 + b cos t`. A [b] of 1 is the cardioid, a [b] above 1
  /// draws an inner loop.
  factory LineSet.limacon({double b = 1.6, int samples = 720}) =>
      LineSet.parametric((t) {
        final r = 1 + b * math.cos(t);
        return (r * math.cos(t), r * math.sin(t));
      }, samples: samples);

  /// The nephroid, an epicycloid with two cusps.
  factory LineSet.nephroid({int samples = 720}) => LineSet.parametric(
    (t) =>
        (3 * math.cos(t) - math.cos(3 * t), 3 * math.sin(t) - math.sin(3 * t)),
    samples: samples,
  );

  /// The epicycloid with [cusps] cusps: a point on a circle that rolls on the
  /// outside of a circle [cusps] times as large. One cusp is the cardioid.
  factory LineSet.epicycloid({int cusps = 5, int samples = 1440}) {
    if (cusps < 1) throw ArgumentError.value(cusps, 'cusps', 'Must be >= 1');
    final k = cusps.toDouble();
    return LineSet.parametric(
      (t) => (
        (k + 1) * math.cos(t) - math.cos((k + 1) * t),
        (k + 1) * math.sin(t) - math.sin((k + 1) * t),
      ),
      samples: samples,
    );
  }

  /// The hypocycloid with [cusps] cusps: a point on a circle that rolls on the
  /// inside of a circle [cusps] times as large. Four cusps is the astroid.
  factory LineSet.hypocycloid({int cusps = 4, int samples = 1440}) {
    if (cusps < 3) throw ArgumentError.value(cusps, 'cusps', 'Must be >= 3');
    final k = cusps.toDouble();
    return LineSet.parametric(
      (t) => (
        (k - 1) * math.cos(t) + math.cos((k - 1) * t),
        (k - 1) * math.sin(t) - math.sin((k - 1) * t),
      ),
      samples: samples,
    );
  }

  /// The spirograph curve: a pen at distance [pen] from the center of a circle
  /// of radius [inner] that rolls inside a circle of radius [outer].
  ///
  /// The curve closes after `inner / gcd(outer, inner)` turns, and the set
  /// covers all of them.
  factory LineSet.spirograph({
    int outer = 5,
    int inner = 3,
    double pen = 5,
    int samplesPerTurn = 360,
  }) {
    if (inner < 1 || outer <= inner) {
      throw ArgumentError('Needs 1 <= inner < outer');
    }
    final turns = inner ~/ _gcd(outer, inner);
    final ratio = (outer - inner) / inner;
    final r = (outer - inner).toDouble();
    return LineSet.parametric(
      (t) => (
        r * math.cos(t) + pen * math.cos(ratio * t),
        r * math.sin(t) - pen * math.sin(ratio * t),
      ),
      to: 2 * math.pi * turns,
      samples: samplesPerTurn * turns,
    );
  }

  /// The rose `r = cos((numerator / denominator) t)`.
  factory LineSet.rose({
    int numerator = 5,
    int denominator = 1,
    int samplesPerTurn = 720,
  }) {
    if (numerator < 1 || denominator < 1) {
      throw ArgumentError('numerator and denominator must be >= 1');
    }
    final k = numerator / denominator;
    return LineSet.parametric(
      (t) => (math.cos(k * t) * math.cos(t), math.cos(k * t) * math.sin(t)),
      to: 2 * math.pi * denominator,
      samples: samplesPerTurn * denominator,
    );
  }

  /// The Lissajous figure `x = sin(a t + phase)`, `y = sin(b t)`.
  factory LineSet.lissajous({
    int a = 3,
    int b = 2,
    double phase = math.pi / 2,
    int samples = 1440,
  }) => LineSet.parametric(
    (t) => (math.sin(a * t + phase), math.sin(b * t)),
    samples: samples,
  );

  /// The Pythagoras tree: a square with two smaller squares on top that
  /// leave a right triangle between them. [angle] (in degrees, 1 to 89) is
  /// the corner of the triangle on the left, 45 gives a symmetric tree.
  ///
  /// The tree holds `2^(depth + 1) - 1` squares, drawn as outlines.
  factory LineSet.pythagorasTree({int depth = 10, double angle = 45}) {
    if (depth < 0 || depth > 13) {
      throw ArgumentError.value(depth, 'depth', 'Must be in 0..13');
    }
    if (angle <= 0 || angle >= 90) {
      throw ArgumentError.value(angle, 'angle', 'Must be in 1..89');
    }
    final theta = angle * math.pi / 180;
    final cosT = math.cos(theta), sinT = math.sin(theta);
    final out = <double>[];
    void square(double ax, double ay, double bx, double by, int d) {
      final dx = bx - ax, dy = by - ay;
      // Up is the left normal of the base.
      final cx = bx - dy, cy = by + dx;
      final dX = ax - dy, dY = ay + dx;
      out.addAll([
        ax,
        ay,
        bx,
        by,
        bx,
        by,
        cx,
        cy,
        cx,
        cy,
        dX,
        dY,
        dX,
        dY,
        ax,
        ay,
      ]);
      if (d == 0) return;
      // The apex: from D toward C, turned by theta and scaled by cos theta.
      final ux = cx - dX, uy = cy - dY;
      final ex = dX + cosT * (ux * cosT - uy * sinT);
      final ey = dY + cosT * (ux * sinT + uy * cosT);
      square(dX, dY, ex, ey, d - 1);
      square(ex, ey, cx, cy, d - 1);
    }

    square(-0.5, 0, 0.5, 0, depth);
    return LineSet._measured(Float32List.fromList(out));
  }

  /// The H tree: an H whose four tips carry smaller Hs, each rotated a
  /// quarter turn. It holds `2^depth - 1` bars.
  factory LineSet.hTree({int depth = 8}) {
    if (depth < 1 || depth > 14) {
      throw ArgumentError.value(depth, 'depth', 'Must be in 1..14');
    }
    final out = <double>[];
    void h(double x, double y, double len, bool horizontal, int d) {
      final half = len / 2;
      final (x1, y1, x2, y2) = horizontal
          ? (x - half, y, x + half, y)
          : (x, y - half, x, y + half);
      out.addAll([x1, y1, x2, y2]);
      if (d == 1) return;
      final next = len / math.sqrt2;
      h(x1, y1, next, !horizontal, d - 1);
      h(x2, y2, next, !horizontal, d - 1);
    }

    h(0, 0, 1, true, depth);
    return LineSet._measured(Float32List.fromList(out));
  }

  /// The Takagi (blancmange) curve: the sum of [terms] sawtooth waves, each
  /// twice as fast and half as tall as the one before.
  factory LineSet.takagi({int terms = 10, int samples = 1024}) {
    if (terms < 1 || terms > 24) {
      throw ArgumentError.value(terms, 'terms', 'Must be in 1..24');
    }
    return LineSet.parametric(
      (x) {
        var y = 0.0;
        var f = 1.0;
        for (var n = 0; n < terms; n++) {
          final v = x * f;
          y += (v - v.roundToDouble()).abs() / f;
          f *= 2;
        }
        return (x, y);
      },
      from: 0,
      to: 1,
      samples: samples,
    );
  }

  /// The epitrochoid: a pen at distance [pen] from the center of a circle of
  /// radius [inner] that rolls on the outside of a circle of radius [outer].
  /// With [pen] equal to [inner] and [outer] equal to [inner], it is the
  /// cardioid.
  factory LineSet.epitrochoid({
    int outer = 3,
    int inner = 1,
    double pen = 1.5,
    int samplesPerTurn = 360,
  }) {
    if (inner < 1 || outer < 1) {
      throw ArgumentError('Needs inner >= 1 and outer >= 1');
    }
    final turns = inner ~/ _gcd(outer, inner);
    final sum = (outer + inner).toDouble();
    final ratio = sum / inner;
    return LineSet.parametric(
      (t) => (
        sum * math.cos(t) - pen * math.cos(ratio * t),
        sum * math.sin(t) - pen * math.sin(ratio * t),
      ),
      to: 2 * math.pi * turns,
      samples: samplesPerTurn * turns,
    );
  }

  /// The cycloid: the path of a point on a rolling circle, for [arches]
  /// arches.
  factory LineSet.cycloid({int arches = 2, int samplesPerArch = 180}) {
    if (arches < 1 || arches > 50) {
      throw ArgumentError.value(arches, 'arches', 'Must be in 1..50');
    }
    return LineSet.parametric(
      (t) => (t - math.sin(t), 1 - math.cos(t)),
      to: 2 * math.pi * arches,
      samples: samplesPerArch * arches,
    );
  }

  /// The Archimedean spiral `r = t`, for [turns] turns.
  factory LineSet.archimedeanSpiral({
    double turns = 5,
    int samplesPerTurn = 180,
  }) {
    if (turns <= 0 || turns > 100) {
      throw ArgumentError.value(turns, 'turns', 'Must be in (0, 100]');
    }
    return LineSet.parametric(
      (t) => (t * math.cos(t), t * math.sin(t)),
      to: 2 * math.pi * turns,
      samples: (samplesPerTurn * turns).ceil(),
    );
  }

  /// The logarithmic spiral `r = e^(growth * t)`, for [turns] turns.
  factory LineSet.logarithmicSpiral({
    double turns = 4,
    double growth = 0.2,
    int samplesPerTurn = 180,
  }) {
    if (turns <= 0 || turns > 100) {
      throw ArgumentError.value(turns, 'turns', 'Must be in (0, 100]');
    }
    return LineSet.parametric(
      (t) => (
        math.exp(growth * t) * math.cos(t),
        math.exp(growth * t) * math.sin(t),
      ),
      to: 2 * math.pi * turns,
      samples: (samplesPerTurn * turns).ceil(),
    );
  }

  /// The involute of a circle: the path of the end of a string unwound from a
  /// circle, for [turns] turns.
  factory LineSet.involute({double turns = 3, int samplesPerTurn = 180}) {
    if (turns <= 0 || turns > 100) {
      throw ArgumentError.value(turns, 'turns', 'Must be in (0, 100]');
    }
    return LineSet.parametric(
      (t) => (math.cos(t) + t * math.sin(t), math.sin(t) - t * math.cos(t)),
      to: 2 * math.pi * turns,
      samples: (samplesPerTurn * turns).ceil(),
    );
  }

  /// The lemniscate of Bernoulli, a figure eight.
  factory LineSet.lemniscate({int samples = 720}) => LineSet.parametric((t) {
    final d = 1 + math.sin(t) * math.sin(t);
    return (math.cos(t) / d, math.sin(t) * math.cos(t) / d);
  }, samples: samples);

  /// The butterfly curve of Temple H. Fay.
  factory LineSet.butterfly({int samples = 4000}) => LineSet.parametric(
    (t) {
      final r =
          math.exp(math.sin(t)) -
          2 * math.cos(4 * t) +
          math.pow(math.sin((2 * t - math.pi) / 24), 5);
      return (math.sin(t) * r, math.cos(t) * r);
    },
    to: 24 * math.pi,
    samples: samples,
  );

  /// The superformula of Johan Gielis, a shape that bends a circle into
  /// flowers, stars and shells. [m] is the number of symmetry axes.
  factory LineSet.superformula({
    int m = 6,
    double n1 = 1,
    double n2 = 1,
    double n3 = 1,
    int samples = 720,
  }) {
    if (m < 1 || n1 == 0) {
      throw ArgumentError('Needs m >= 1 and n1 != 0');
    }
    return LineSet.parametric(
      (t) {
        final a = math.pow(math.cos(m * t / 4).abs(), n2);
        final b = math.pow(math.sin(m * t / 4).abs(), n3);
        final r = math.pow(a + b, -1 / n1).toDouble();
        return (r * math.cos(t), r * math.sin(t));
      },
      to: 2 * math.pi * (m.isOdd ? 2 : 1),
      samples: samples,
    );
  }

  /// The Maurer rose: the rose `r = sin(n t)` sampled every [step] degrees,
  /// with straight lines between the samples.
  factory LineSet.maurerRose({int n = 6, int step = 71}) {
    if (n < 1 || step < 1 || step > 359) {
      throw ArgumentError('Needs n >= 1 and 1 <= step <= 359');
    }
    final pts = Float32List(361 * 2);
    for (var k = 0; k <= 360; k++) {
      final theta = k * step * math.pi / 180;
      final r = math.sin(n * theta);
      pts[k * 2] = r * math.cos(theta);
      pts[k * 2 + 1] = r * math.sin(theta);
    }
    return LineSet.polyline(pts);
  }

  /// A harmonograph: two damped pendulums on each axis. [decay] sets how fast
  /// the drawing fades into the center.
  factory LineSet.harmonograph({double decay = 0.012, int samples = 6000}) =>
      LineSet.parametric(
        (t) {
          final e = math.exp(-decay * t);
          return (
            e * (math.sin(2.01 * t) + math.sin(3 * t + 1)),
            e * (math.sin(3.02 * t) + math.sin(2 * t + 2)),
          );
        },
        to: 200,
        samples: samples,
      );

  /// The Apollonian gasket: circles that touch in threes, packed inside a
  /// bigger circle until the gaps are tiny. It starts from an outer circle and
  /// three inner ones, then fills each gap with the one circle that touches
  /// its three neighbours (Descartes' circle theorem).
  ///
  /// [depth] (1 to 7) sets how many times the gaps are filled. With
  /// [symmetric] the three first circles are equal, otherwise the classic
  /// start of two big circles and one on top is used. Circles smaller than
  /// [minRadius] (relative to the outer circle) are skipped.
  factory LineSet.apollonianGasket({
    int depth = 5,
    bool symmetric = false,
    double minRadius = 0.004,
  }) {
    if (depth < 1 || depth > 7) {
      throw ArgumentError.value(depth, 'depth', 'Must be in 1..7');
    }
    if (minRadius <= 0 || minRadius >= 1) {
      throw ArgumentError.value(minRadius, 'minRadius', 'Must be in (0, 1)');
    }
    // A circle is kept as (bend, bend * x, bend * y). The fourth circle of a
    // touching set is then a plain linear sum: 2 (a + b + c) - d.
    final List<List<double>> start;
    if (symmetric) {
      const bend = 1 + 2 / 1.7320508075688772;
      const ring = 1 - 1 / bend;
      start = [
        [-1, 0, 0],
        for (var i = 0; i < 3; i++)
          [
            bend,
            bend * ring * math.cos(math.pi / 2 + i * 2 * math.pi / 3),
            bend * ring * math.sin(math.pi / 2 + i * 2 * math.pi / 3),
          ],
      ];
    } else {
      start = [
        [-1, 0, 0],
        [2, -1, 0],
        [2, 1, 0],
        [3, 0, 2],
      ];
    }
    final out = <double>[];
    void draw(List<double> c) {
      final r = 1 / c[0].abs();
      _circle(
        out,
        c[1] / c[0],
        c[2] / c[0],
        r,
        (10 + 110 * math.sqrt(r)).round(),
      );
    }

    void fill(List<List<double>> q, int skip, int d) {
      if (d == 0) return;
      for (var i = 0; i < 4; i++) {
        if (i == skip) continue;
        final n = List<double>.generate(3, (k) {
          var sum = 0.0;
          for (var j = 0; j < 4; j++) {
            if (j != i) sum += q[j][k];
          }
          return 2 * sum - q[i][k];
        });
        if (1 / n[0].abs() < minRadius) continue;
        draw(n);
        final next = [for (final c in q) c];
        next[i] = n;
        fill(next, i, d - 1);
      }
    }

    for (final c in start) {
      draw(c);
    }
    fill(start, -1, depth);
    return LineSet._measured(Float32List.fromList(out));
  }

  /// Ford circles: for every fraction `p/q` in lowest terms between 0 and 1
  /// with `q <= maxDenominator`, a circle of radius `1 / (2 q^2)` that rests
  /// on the line at `p/q`. No two circles overlap, and two touch exactly when
  /// their fractions are neighbours in a Farey sequence.
  ///
  /// [maxDenominator] is from 2 to 150. The baseline is drawn when
  /// [baseline] is `true`.
  factory LineSet.fordCircles({int maxDenominator = 40, bool baseline = true}) {
    if (maxDenominator < 2 || maxDenominator > 150) {
      throw ArgumentError.value(
        maxDenominator,
        'maxDenominator',
        'Must be in 2..150',
      );
    }
    final out = <double>[];
    for (var q = 1; q <= maxDenominator; q++) {
      final r = 1 / (2 * q * q);
      for (var p = 0; p <= q; p++) {
        if (_gcd(p, q) != 1) continue;
        _circle(out, p / q, r, r, (8 + 56 * math.sqrt(2 * r)).round());
      }
    }
    if (baseline) out.addAll([0, 0, 1, 0]);
    return LineSet._measured(Float32List.fromList(out));
  }

  /// The Farey diagram: for every pair of fractions that are neighbours in a
  /// Farey sequence of order [order], a half circle over the line between
  /// them. The arcs never cross, and they tile the hyperbolic plane with
  /// triangles. This is the pair of Ford circles seen as a graph.
  ///
  /// [order] is from 1 to 80.
  factory LineSet.fareyDiagram({int order = 12}) {
    if (order < 1 || order > 80) {
      throw ArgumentError.value(order, 'order', 'Must be in 1..80');
    }
    final out = <double>[];
    void arc(int a, int b, int c, int d) {
      final x1 = a / b, x2 = c / d;
      final r = (x2 - x1) / 2;
      _circle(
        out,
        x1 + r,
        0,
        r,
        (8 + 56 * math.sqrt(2 * r)).round(),
        sweep: math.pi,
      );
    }

    void edge(int a, int b, int c, int d) {
      arc(a, b, c, d);
      if (b + d > order) return;
      edge(a, b, a + c, b + d);
      edge(a + c, b + d, c, d);
    }

    edge(0, 1, 1, 1);
    return LineSet._measured(Float32List.fromList(out));
  }

  /// Appends a circle (or the upper arc of [sweep] radians) as segments.
  static void _circle(
    List<double> out,
    double cx,
    double cy,
    double r,
    int n, {
    double sweep = 2 * math.pi,
  }) {
    final steps = n < 6 ? 6 : n;
    var px = cx + r, py = cy;
    for (var i = 1; i <= steps; i++) {
      final t = sweep * i / steps;
      final x = cx + r * math.cos(t), y = cy + r * math.sin(t);
      out.addAll([px, py, x, y]);
      px = x;
      py = y;
    }
  }

  factory LineSet._measured(Float32List s) {
    if (s.isEmpty) return LineSet(s, Rect.zero);
    var minX = s[0], maxX = s[0], minY = s[1], maxY = s[1];
    for (var i = 0; i < s.length; i += 2) {
      final x = s[i], y = s[i + 1];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
    return LineSet(s, Rect.fromLTRB(minX, minY, maxX, maxY));
  }

  static int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);
}
