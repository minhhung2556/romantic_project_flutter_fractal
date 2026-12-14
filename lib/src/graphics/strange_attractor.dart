import 'dart:math' as math;
import 'dart:typed_data';

import 'point_cloud.dart';

/// The kind of map or flow behind a [StrangeAttractor].
enum AttractorKind {
  /// Henon map, with parameters `a, b`.
  henon,

  /// Clifford attractor, with parameters `a, b, c, d`.
  clifford,

  /// Peter de Jong attractor, with parameters `a, b, c, d`.
  deJong,

  /// Ikeda map, with parameter `u`.
  ikeda,

  /// Lorenz system, with parameters `sigma, rho, beta`. The cloud shows the
  /// x and z axes.
  lorenz,
}

/// A strange attractor, drawn as the cloud of points its orbit visits.
class StrangeAttractor {
  /// The kind of map or flow.
  final AttractorKind kind;

  /// The parameters, in the order documented on [AttractorKind].
  final List<double> parameters;

  /// Creates an attractor.
  const StrangeAttractor(this.kind, this.parameters);

  /// Henon attractor with the classic parameters.
  static const henon = StrangeAttractor(AttractorKind.henon, [1.4, 0.3]);

  /// A Clifford attractor.
  static const clifford = StrangeAttractor(AttractorKind.clifford, [
    -1.4,
    1.6,
    1.0,
    0.7,
  ]);

  /// A Peter de Jong attractor.
  static const deJong = StrangeAttractor(AttractorKind.deJong, [
    1.4,
    -2.3,
    2.4,
    -2.1,
  ]);

  /// Ikeda attractor.
  static const ikeda = StrangeAttractor(AttractorKind.ikeda, [0.9]);

  /// Lorenz attractor with the classic parameters.
  static const lorenz = StrangeAttractor(AttractorKind.lorenz, [10, 28, 8 / 3]);

  /// Iterates the attractor and returns [points] points.
  ///
  /// Throws an [ArgumentError] when [points] is outside
  /// `1..PointCloud.maxPoints`, and a [StateError] when the orbit leaves the
  /// range of a double (the parameters have no attractor).
  PointCloud generate({int points = 60000}) {
    if (points < 1 || points > PointCloud.maxPoints) {
      throw ArgumentError.value(
        points,
        'points',
        'Must be in 1..${PointCloud.maxPoints}',
      );
    }
    final out = Float32List(points * 2);
    var x = 0.1, y = 0.3, z = 0.0;
    if (kind == AttractorKind.lorenz) {
      x = 1;
      y = 1;
      z = 1;
    }
    final p = parameters;
    const warmUp = 100;
    const lorenzDt = 0.005;
    const lorenzWarmUp = 1000;
    final total =
        points + (kind == AttractorKind.lorenz ? lorenzWarmUp : warmUp);
    final skip = total - points;
    for (var i = 0; i < total; i++) {
      switch (kind) {
        case AttractorKind.henon:
          final nx = 1 - p[0] * x * x + y;
          y = p[1] * x;
          x = nx;
        case AttractorKind.clifford:
          final nx = math.sin(p[0] * y) + p[2] * math.cos(p[0] * x);
          final ny = math.sin(p[1] * x) + p[3] * math.cos(p[1] * y);
          x = nx;
          y = ny;
        case AttractorKind.deJong:
          final nx = math.sin(p[0] * y) - math.cos(p[1] * x);
          final ny = math.sin(p[2] * x) - math.cos(p[3] * y);
          x = nx;
          y = ny;
        case AttractorKind.ikeda:
          final t = 0.4 - 6 / (1 + x * x + y * y);
          final nx = 1 + p[0] * (x * math.cos(t) - y * math.sin(t));
          final ny = p[0] * (x * math.sin(t) + y * math.cos(t));
          x = nx;
          y = ny;
        case AttractorKind.lorenz:
          (double, double, double) f(double a, double b, double c) =>
              (p[0] * (b - a), a * (p[1] - c) - b, a * b - p[2] * c);
          final k1 = f(x, y, z);
          final k2 = f(
            x + lorenzDt / 2 * k1.$1,
            y + lorenzDt / 2 * k1.$2,
            z + lorenzDt / 2 * k1.$3,
          );
          final k3 = f(
            x + lorenzDt / 2 * k2.$1,
            y + lorenzDt / 2 * k2.$2,
            z + lorenzDt / 2 * k2.$3,
          );
          final k4 = f(
            x + lorenzDt * k3.$1,
            y + lorenzDt * k3.$2,
            z + lorenzDt * k3.$3,
          );
          x += lorenzDt / 6 * (k1.$1 + 2 * k2.$1 + 2 * k3.$1 + k4.$1);
          y += lorenzDt / 6 * (k1.$2 + 2 * k2.$2 + 2 * k3.$2 + k4.$2);
          z += lorenzDt / 6 * (k1.$3 + 2 * k2.$3 + 2 * k3.$3 + k4.$3);
      }
      if (!x.isFinite || !y.isFinite || !z.isFinite) {
        throw StateError(
          'The orbit diverged: these parameters have no attractor.',
        );
      }
      if (i >= skip) {
        final n = i - skip;
        out[2 * n] = x;
        out[2 * n + 1] = kind == AttractorKind.lorenz ? z : y;
      }
    }
    return PointCloud.measured(out);
  }
}
