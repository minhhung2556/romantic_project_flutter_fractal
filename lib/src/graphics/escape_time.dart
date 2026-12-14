import 'dart:math' as math;
import 'dart:typed_data';

/// The family of an [EscapeTimeFractal].
enum EscapeTimeType {
  /// `z = z^2 + c`, with `c` the pixel.
  mandelbrot,

  /// `z = z^2 + c`, with `z` the pixel and a fixed `c`.
  julia,

  /// Like Mandelbrot, with `|re|` and `|im|` taken before squaring.
  burningShip,

  /// Like Mandelbrot, with the conjugate of `z` squared.
  tricorn,

  /// Newton's method on `z^3 - 1`, colored by the root it reaches.
  newton,

  /// `z = z^power + c`, with `c` the pixel. The power is
  /// [EscapeTimeFractal.power].
  multibrot,

  /// `z = z^2 + c + p * previous z`, with `z` the pixel: a Julia set with
  /// memory.
  phoenix,

  /// Like Mandelbrot, with `|re|` of the square taken: a set with a lace edge.
  celtic,

  /// The Lyapunov fractal of the logistic map `x = r x (1 - x)`, where `r`
  /// follows the sequence `AB` and the pixel gives `A` and `B`. Order shows
  /// as color and chaos as black.
  lyapunov,

  /// `z = conj(z)^power + c`, with `c` the pixel: the tricorn with a higher
  /// power. The power is [EscapeTimeFractal.power].
  multicorn,

  /// The magnet fractal: `z = ((z^2 + c - 1) / (2z + c - 2))^2`. Points that
  /// settle on 1 stay black, the rest color by the escape time.
  magnet,
}

/// An escape time fractal rendered to RGBA pixels.
class EscapeTimeFractal {
  /// The family.
  final EscapeTimeType type;

  /// The most iterations tried for one pixel.
  final int maxIterations;

  /// The constant `c` of the [EscapeTimeType.julia] set.
  final double juliaReal, juliaImaginary;

  /// Creates a fractal.
  const EscapeTimeFractal(
    this.type, {
    this.maxIterations = 120,
    this.juliaReal = -0.8,
    this.juliaImaginary = 0.156,
    this.power = 3,
    this.lyapunovSequence = 'AB',
  }) : assert(maxIterations > 0),
       assert(power >= 2 && power <= 8),
       assert(lyapunovSequence.length > 0);

  /// The pattern of the [EscapeTimeType.lyapunov] set: each `A` uses the first
  /// pixel value for the rate and each other letter uses the second. Try
  /// `AB`, `AAB`, `ABB` or `BBBBBBAAAAAA`.
  final String lyapunovSequence;

  /// The exponent of the [EscapeTimeType.multibrot] set, from 2 to 8.
  final int power;

  /// The view that shows the whole set: `(centerX, centerY, width)`.
  (double, double, double) get defaultView => switch (type) {
    EscapeTimeType.mandelbrot => (-0.5, 0, 3.2),
    EscapeTimeType.julia => (0, 0, 3.2),
    EscapeTimeType.burningShip => (-0.45, -0.5, 3.6),
    EscapeTimeType.tricorn => (-0.3, 0, 3.6),
    EscapeTimeType.newton => (0, 0, 3),
    EscapeTimeType.multibrot => (0, 0, 3),
    EscapeTimeType.phoenix => (0, 0, 3),
    EscapeTimeType.celtic => (-0.5, 0, 3.6),
    EscapeTimeType.lyapunov => (3, 3, 2),
    EscapeTimeType.multicorn => (0, 0, 3.4),
    EscapeTimeType.magnet => (1, 0, 5),
  };

  static final Uint8List _palette = _buildPalette();

  static Uint8List _buildPalette() {
    final out = Uint8List(256 * 3);
    for (var i = 0; i < 256; i++) {
      final h = i / 256 * 6;
      final x = 1 - (h % 2 - 1).abs();
      final (r, g, b) = switch (h.floor()) {
        0 => (1.0, x, 0.0),
        1 => (x, 1.0, 0.0),
        2 => (0.0, 1.0, x),
        3 => (0.0, x, 1.0),
        4 => (x, 0.0, 1.0),
        _ => (1.0, 0.0, x),
      };
      out[3 * i] = (40 + 215 * r).round();
      out[3 * i + 1] = (40 + 215 * g).round();
      out[3 * i + 2] = (40 + 215 * b).round();
    }
    return out;
  }

  /// Renders `width * height` pixels as RGBA bytes.
  ///
  /// The view is centred on ([centerX], [centerY]) and spans [viewWidth] units
  /// across; the height follows the aspect ratio. Pass the values of
  /// [defaultView] to see the whole set.
  Uint8List render({
    required int width,
    required int height,
    required double centerX,
    required double centerY,
    required double viewWidth,
  }) {
    if (width < 1 || height < 1 || width * height > 16000000) {
      throw ArgumentError('The image must hold 1..16000000 pixels');
    }
    if (viewWidth <= 0) {
      throw ArgumentError.value(viewWidth, 'viewWidth', 'Must be > 0');
    }
    final out = Uint8List(width * height * 4);
    final unit = viewWidth / width;
    final left = centerX - viewWidth / 2;
    final top = centerY - unit * height / 2;
    for (var py = 0; py < height; py++) {
      final im = top + py * unit;
      for (var px = 0; px < width; px++) {
        final re = left + px * unit;
        final o = (py * width + px) * 4;
        out[o + 3] = 255;
        if (type == EscapeTimeType.newton) {
          _newton(re, im, out, o);
        } else if (type == EscapeTimeType.lyapunov) {
          _lyapunov(re, im, out, o);
        } else {
          _escape(re, im, out, o);
        }
      }
    }
    return out;
  }

  void _escape(double re, double im, Uint8List out, int o) {
    var zr = 0.0, zi = 0.0, cr = re, ci = im;
    switch (type) {
      case EscapeTimeType.julia:
        zr = re;
        zi = im;
        cr = juliaReal;
        ci = juliaImaginary;
      case EscapeTimeType.phoenix:
        zr = re;
        zi = im;
        cr = 0.5667;
        ci = 0;
      case EscapeTimeType.multibrot:
      case EscapeTimeType.multicorn:
      case EscapeTimeType.magnet:
        zr = 0;
        zi = 0;
      case EscapeTimeType.mandelbrot:
        // Points of the main cardioid and the period 2 bulb never escape.
        final q = (re - 0.25) * (re - 0.25) + im * im;
        if (q * (q + (re - 0.25)) <= 0.25 * im * im ||
            (re + 1) * (re + 1) + im * im <= 0.0625) {
          return;
        }
      default:
        break;
    }
    var i = 0;
    var pr = 0.0, pi = 0.0; // previous z, for the phoenix set
    var r2 = zr * zr + zi * zi;
    while (r2 <= 256 && i < maxIterations) {
      final double nr, ni;
      switch (type) {
        case EscapeTimeType.burningShip:
          final ar = zr.abs(), ai = zi.abs();
          nr = ar * ar - ai * ai + cr;
          ni = 2 * ar * ai + ci;
        case EscapeTimeType.tricorn:
          nr = zr * zr - zi * zi + cr;
          ni = -2 * zr * zi + ci;
        case EscapeTimeType.celtic:
          nr = (zr * zr - zi * zi).abs() + cr;
          ni = 2 * zr * zi + ci;
        case EscapeTimeType.phoenix:
          nr = zr * zr - zi * zi + cr - 0.5 * pr;
          ni = 2 * zr * zi + ci - 0.5 * pi;
        case EscapeTimeType.magnet:
          // ((z^2 + c - 1) / (2z + c - 2))^2
          final tr = zr * zr - zi * zi + cr - 1, ti = 2 * zr * zi + ci;
          final br = 2 * zr + cr - 2, bi = 2 * zi + ci;
          final den = br * br + bi * bi;
          if (den < 1e-20) return;
          final qr = (tr * br + ti * bi) / den, qi = (ti * br - tr * bi) / den;
          nr = qr * qr - qi * qi;
          ni = 2 * qr * qi;
          final dr = nr - 1;
          if (dr * dr + ni * ni < 1e-8) return;
        case EscapeTimeType.multicorn:
          var ar = zr, ai = -zi;
          for (var k = 1; k < power; k++) {
            final t = ar * zr + ai * zi;
            ai = ai * zr - ar * zi;
            ar = t;
          }
          nr = ar + cr;
          ni = ai + ci;
        case EscapeTimeType.multibrot:
          var ar = zr, ai = zi;
          for (var k = 1; k < power; k++) {
            final t = ar * zr - ai * zi;
            ai = ar * zi + ai * zr;
            ar = t;
          }
          nr = ar + cr;
          ni = ai + ci;
        default:
          nr = zr * zr - zi * zi + cr;
          ni = 2 * zr * zi + ci;
      }
      pr = zr;
      pi = zi;
      zr = nr;
      zi = ni;
      r2 = zr * zr + zi * zi;
      i++;
    }
    if (i >= maxIterations) return;
    final smooth = i + 1 - math.log(math.log(r2) / 2) / math.ln2;
    final index = (smooth * 8).floor() & 255;
    out[o] = _palette[3 * index];
    out[o + 1] = _palette[3 * index + 1];
    out[o + 2] = _palette[3 * index + 2];
  }

  void _lyapunov(double a, double b, Uint8List out, int o) {
    if (a <= 0 || b <= 0 || a > 4 || b > 4) return;
    var x = 0.5;
    var sum = 0.0;
    final steps = maxIterations;
    // Let the orbit settle, then average the log of the slope.
    final seq = lyapunovSequence;
    double rate(int i) => seq.codeUnitAt(i % seq.length) == 0x41 ? a : b;
    for (var i = 0; i < 20; i++) {
      final r = rate(i);
      x = r * x * (1 - x);
    }
    for (var i = 0; i < steps; i++) {
      final r = rate(i);
      x = r * x * (1 - x);
      final d = (r * (1 - 2 * x)).abs();
      sum += math.log(d < 1e-12 ? 1e-12 : d);
    }
    final lambda = sum / steps;
    if (lambda >= 0) return;
    final t = math.min(-lambda * 2, 1.0);
    out[o] = (30 + 225 * (1 - t)).round();
    out[o + 1] = (80 + 175 * t).round();
    out[o + 2] = (255 * (0.4 + 0.6 * t)).round();
  }

  void _newton(double re, double im, Uint8List out, int o) {
    var zr = re, zi = im;
    const sqrt3over2 = 0.8660254037844386;
    const roots = [(1.0, 0.0), (-0.5, sqrt3over2), (-0.5, -sqrt3over2)];
    for (var i = 0; i < maxIterations; i++) {
      // z - (z^3 - 1) / (3 z^2)
      final r2 = zr * zr - zi * zi;
      final i2 = 2 * zr * zi;
      final dr = 3 * r2, di = 3 * i2;
      final den = dr * dr + di * di;
      if (den < 1e-20) return;
      final z3r = r2 * zr - i2 * zi - 1;
      final z3i = r2 * zi + i2 * zr;
      zr -= (z3r * dr + z3i * di) / den;
      zi -= (z3i * dr - z3r * di) / den;
      for (var k = 0; k < 3; k++) {
        final dx = zr - roots[k].$1, dy = zi - roots[k].$2;
        if (dx * dx + dy * dy < 1e-6) {
          final shade = 1 - math.min(i, 30) / 40;
          const base = [(255, 90, 90), (90, 255, 140), (110, 150, 255)];
          out[o] = (base[k].$1 * shade).round();
          out[o + 1] = (base[k].$2 * shade).round();
          out[o + 2] = (base[k].$3 * shade).round();
          return;
        }
      }
    }
  }
}
