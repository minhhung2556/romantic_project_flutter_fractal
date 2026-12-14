import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

/// A set of 2D points packed as `x, y` pairs, with their bounds.
///
/// Coordinates use a y-up system, like a math plot. [FractalPoints] flips the
/// y axis for you.
class PointCloud {
  /// Points packed as `x, y` for each point.
  final Float32List points;

  /// The smallest rectangle that contains every point.
  final Rect bounds;

  /// Creates a cloud from packed [points] and their [bounds].
  const PointCloud(this.points, this.bounds);

  /// Creates a cloud from packed [points], measuring the bounds.
  factory PointCloud.measured(Float32List points) {
    if (points.isEmpty) return PointCloud(points, Rect.zero);
    var minX = points[0], maxX = points[0];
    var minY = points[1], maxY = points[1];
    for (var i = 2; i < points.length; i += 2) {
      final x = points[i], y = points[i + 1];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
    return PointCloud(points, Rect.fromLTRB(minX, minY, maxX, maxY));
  }

  /// The sunflower spiral of [count] seeds (Vogel's model).
  ///
  /// Seed `n` sits at radius `sqrt(n)` and at angle `n * angle` degrees. The
  /// default angle is the golden angle.
  factory PointCloud.phyllotaxis(int count, {double angle = goldenAngle}) {
    if (count < 0 || count > maxPoints) {
      throw ArgumentError.value(count, 'count', 'Must be in 0..$maxPoints');
    }
    final out = Float32List(count * 2);
    final step = angle * math.pi / 180;
    for (var n = 0; n < count; n++) {
      final r = math.sqrt(n);
      out[2 * n] = r * math.cos(n * step);
      out[2 * n + 1] = r * math.sin(n * step);
    }
    return PointCloud.measured(out);
  }

  /// The golden angle in degrees.
  static const double goldenAngle = 137.50776405003785;

  /// The largest number of points any generator builds.
  static const int maxPoints = 2000000;

  /// The number of points.
  int get length => points.length ~/ 2;
}
