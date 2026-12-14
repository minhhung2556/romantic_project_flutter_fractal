import 'dart:typed_data';
import 'dart:ui' show Rect;

/// Filled squares or rectangles that make up a fractal, packed as
/// `left, top, right, bottom`. Coordinates use a y-down system.
class BlockSet {
  /// Rectangles packed as `l, t, r, b` for each block.
  final Float32List rects;

  /// The smallest rectangle that contains every block.
  final Rect bounds;

  /// Creates a set from packed [rects] and their [bounds].
  const BlockSet(this.rects, this.bounds);

  /// The number of blocks.
  int get length => rects.length ~/ 4;

  /// The largest number of blocks any generator builds.
  static const int maxBlocks = 300000;

  /// The Sierpinski carpet after [level] steps: `8^level` squares.
  factory BlockSet.sierpinskiCarpet(int level) => _grid(level, const [
    (0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2), //
  ]);

  /// The Vicsek fractal in its saltire form (an X that repeats) after [level]
  /// steps: `5^level` squares. See [BlockSet.vicsekCross] for the plus form.
  factory BlockSet.vicsek(int level) => _grid(level, const [
    (0, 0), (2, 0), (1, 1), (0, 2), (2, 2), //
  ]);

  /// The Vicsek fractal in its cross form (a plus sign that repeats) after
  /// [level] steps: `5^level` squares.
  factory BlockSet.vicsekCross(int level) => _grid(level, const [
    (1, 0), (0, 1), (1, 1), (2, 1), (1, 2), //
  ]);

  /// Cantor dust after [level] steps: the corner squares of a grid that
  /// repeats, `4^level` squares in all.
  factory BlockSet.cantorDust(int level) => _grid(level, const [
    (0, 0), (2, 0), (0, 2), (2, 2), //
  ]);

  /// The Cantor set after [level] steps, one row per step from the top.
  ///
  /// Row `k` holds `2^k` bars, so it holds `2^(level + 1) - 1` bars in total.
  factory BlockSet.cantor(int level) {
    if (level < 0 || level > 14) {
      throw ArgumentError.value(level, 'level', 'Must be in 0..14');
    }
    final out = <double>[];
    var bars = <(double, double)>[(0, 1)];
    for (var row = 0; row <= level; row++) {
      for (final (l, r) in bars) {
        out.addAll([l, row * 2.0, r, row * 2.0 + 1]);
      }
      if (row == level) break;
      bars = [
        for (final (l, r) in bars) ...[
          (l, l + (r - l) / 3),
          (r - (r - l) / 3, r),
        ],
      ];
    }
    return BlockSet(
      Float32List.fromList(out),
      Rect.fromLTRB(0, 0, 1, level * 2.0 + 1),
    );
  }

  /// Pascal's triangle modulo [modulus], with a block for each entry that is
  /// not a multiple of [modulus]. A modulus of 2 gives the Sierpinski
  /// triangle, and other primes give similar triangles with more branches.
  ///
  /// The triangle has [rows] rows, from 1 to 512.
  factory BlockSet.pascalTriangle(int rows, {int modulus = 2}) {
    if (rows < 1 || rows > 512) {
      throw ArgumentError.value(rows, 'rows', 'Must be in 1..512');
    }
    if (modulus < 2) {
      throw ArgumentError.value(modulus, 'modulus', 'Must be >= 2');
    }
    final out = <double>[];
    var row = <int>[1 % modulus];
    for (var r = 0; r < rows; r++) {
      // Row r is centered: entry c starts at x = c * 2 - r.
      for (var c = 0; c <= r; c++) {
        if (row[c] != 0) {
          final x = c * 2.0 - r;
          out.addAll([x, r.toDouble(), x + 2, r + 1.0]);
        }
      }
      final next = List<int>.filled(r + 2, 0);
      for (var c = 0; c <= r + 1; c++) {
        final left = c > 0 ? row[c - 1] : 0;
        final right = c <= r ? row[c] : 0;
        next[c] = (left + right) % modulus;
      }
      row = next;
    }
    return BlockSet(
      Float32List.fromList(out),
      Rect.fromLTRB(-rows + 1.0, 0, rows + 1.0, rows.toDouble()),
    );
  }

  static BlockSet _grid(int level, List<(int, int)> cells) {
    if (level < 0) {
      throw ArgumentError.value(level, 'level', 'Must not be < 0');
    }
    var count = 1;
    for (var i = 0; i < level; i++) {
      count *= cells.length;
      if (count > maxBlocks) {
        throw ArgumentError.value(
          level,
          'level',
          'Would build more than $maxBlocks blocks',
        );
      }
    }
    final out = Float32List(count * 4);
    var written = 0;
    void build(int depth, double x, double y, double size) {
      if (depth == level) {
        out[written++] = x;
        out[written++] = y;
        out[written++] = x + size;
        out[written++] = y + size;
        return;
      }
      final s = size / 3;
      for (final (cx, cy) in cells) {
        build(depth + 1, x + cx * s, y + cy * s, s);
      }
    }

    build(0, 0, 0, 1);
    return BlockSet(out, const Rect.fromLTRB(0, 0, 1, 1));
  }
}
