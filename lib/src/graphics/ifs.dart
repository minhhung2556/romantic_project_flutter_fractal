import 'dart:math' as math;
import 'dart:typed_data';

import 'point_cloud.dart';

/// One affine map of an [Ifs]: `x' = a x + b y + e` and `y' = c x + d y + f`.
class IfsTransform {
  /// Matrix entries.
  final double a, b, c, d;

  /// Translation.
  final double e, f;

  /// The weight used to pick this map in the chaos game.
  final double probability;

  /// Creates a map.
  const IfsTransform({
    required this.a,
    required this.b,
    required this.c,
    required this.d,
    this.e = 0,
    this.f = 0,
    this.probability = 1,
  }) : assert(probability > 0);
}

/// An iterated function system, drawn with the chaos game: start anywhere and
/// keep applying a randomly chosen map, and the points fall onto the attractor.
class Ifs {
  /// The maps of the system.
  final List<IfsTransform> transforms;

  /// Creates a system.
  const Ifs(this.transforms);

  /// Barnsley fern.
  static const fern = Ifs([
    IfsTransform(a: 0, b: 0, c: 0, d: 0.16, probability: 0.01),
    IfsTransform(
      a: 0.85,
      b: 0.04,
      c: -0.04,
      d: 0.85,
      f: 1.6,
      probability: 0.85,
    ),
    IfsTransform(a: 0.2, b: -0.26, c: 0.23, d: 0.22, f: 1.6, probability: 0.07),
    IfsTransform(
      a: -0.15,
      b: 0.28,
      c: 0.26,
      d: 0.24,
      f: 0.44,
      probability: 0.07,
    ),
  ]);

  /// Sierpinski triangle.
  static const sierpinskiTriangle = Ifs([
    IfsTransform(a: 0.5, b: 0, c: 0, d: 0.5),
    IfsTransform(a: 0.5, b: 0, c: 0, d: 0.5, e: 0.5),
    IfsTransform(a: 0.5, b: 0, c: 0, d: 0.5, e: 0.25, f: 0.5),
  ]);

  /// Sierpinski carpet.
  static final sierpinskiCarpet = Ifs([
    for (var y = 0; y < 3; y++)
      for (var x = 0; x < 3; x++)
        if (!(x == 1 && y == 1))
          IfsTransform(a: 1 / 3, b: 0, c: 0, d: 1 / 3, e: x / 3, f: y / 3),
  ]);

  /// Vicsek fractal.
  static final vicsek = Ifs([
    for (final (x, y) in const [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)])
      IfsTransform(a: 1 / 3, b: 0, c: 0, d: 1 / 3, e: x / 3, f: y / 3),
  ]);

  /// Koch curve.
  static final koch = Ifs([
    const IfsTransform(a: 1 / 3, b: 0, c: 0, d: 1 / 3),
    IfsTransform(
      a: 1 / 6,
      b: -math.sqrt(3) / 6,
      c: math.sqrt(3) / 6,
      d: 1 / 6,
      e: 1 / 3,
    ),
    IfsTransform(
      a: 1 / 6,
      b: math.sqrt(3) / 6,
      c: -math.sqrt(3) / 6,
      d: 1 / 6,
      e: 0.5,
      f: math.sqrt(3) / 6,
    ),
    const IfsTransform(a: 1 / 3, b: 0, c: 0, d: 1 / 3, e: 2 / 3),
  ]);

  /// Heighway dragon.
  static const dragon = Ifs([
    IfsTransform(a: 0.5, b: -0.5, c: 0.5, d: 0.5),
    IfsTransform(a: -0.5, b: -0.5, c: 0.5, d: -0.5, e: 1),
  ]);

  /// Plays the chaos game and returns [points] points.
  ///
  /// The same [seed] gives the same picture. Throws an [ArgumentError] when
  /// [points] is outside `1..PointCloud.maxPoints`.
  PointCloud generate({int points = 40000, int seed = 1}) {
    if (points < 1 || points > PointCloud.maxPoints) {
      throw ArgumentError.value(
        points,
        'points',
        'Must be in 1..${PointCloud.maxPoints}',
      );
    }
    if (transforms.isEmpty) throw StateError('An IFS needs at least one map');
    final random = math.Random(seed);
    var total = 0.0;
    for (final t in transforms) {
      total += t.probability;
    }
    final out = Float32List(points * 2);
    var x = 0.0, y = 0.0;
    const warmUp = 20;
    for (var i = 0; i < points + warmUp; i++) {
      var pick = random.nextDouble() * total;
      var chosen = transforms.last;
      for (final t in transforms) {
        pick -= t.probability;
        if (pick <= 0) {
          chosen = t;
          break;
        }
      }
      final nx = chosen.a * x + chosen.b * y + chosen.e;
      final ny = chosen.c * x + chosen.d * y + chosen.f;
      x = nx;
      y = ny;
      if (i >= warmUp) {
        out[2 * (i - warmUp)] = x;
        out[2 * (i - warmUp) + 1] = y;
      }
    }
    return PointCloud.measured(out);
  }
}
