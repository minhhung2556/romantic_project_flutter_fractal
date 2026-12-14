import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../graphics/block_fractals.dart';

/// Draws a [BlockSet] (Sierpinski carpet, Vicsek fractal, Cantor set) scaled
/// to fit, with one draw call. The picture does not animate.
class FractalBlocks extends StatelessWidget {
  /// The blocks to draw.
  final BlockSet blocks;

  /// Width and height of the drawing area.
  final double size;

  /// The block color. When `null`, the ink follows the theme brightness.
  final Color? color;

  /// Colors the blocks with a rainbow gradient. [color] is ignored when `true`.
  final bool rainbow;

  /// Accessibility label.
  final String? semanticLabel;

  /// Create a [FractalBlocks].
  const FractalBlocks({
    super.key,
    required this.blocks,
    this.size = 240,
    this.color,
    this.rainbow = false,
    this.semanticLabel,
  }) : assert(size > 0);

  @override
  Widget build(BuildContext context) {
    final ink =
        color ??
        (Theme.brightnessOf(context) == Brightness.dark
            ? const Color(0xFFEDEDED)
            : const Color(0xFF1B1B1B));
    return Semantics(
      label: semanticLabel ?? 'Fractal blocks',
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: FractalBlocksPainter(
              blocks: blocks,
              color: ink,
              rainbow: rainbow,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a [BlockSet] fitted into the canvas.
class FractalBlocksPainter extends CustomPainter {
  /// The blocks to paint.
  final BlockSet blocks;

  /// The block color, used when [rainbow] is `false`.
  final Color color;

  /// Colors the blocks with a rainbow gradient.
  final bool rainbow;

  Size? _builtFor;
  ui.Vertices? _vertices;

  /// Creates a painter.
  FractalBlocksPainter({
    required this.blocks,
    required this.color,
    this.rainbow = false,
  });

  ui.Vertices _build(Size size) {
    if (_vertices != null && _builtFor == size) return _vertices!;
    final src = blocks.rects;
    final b = blocks.bounds;
    final w = b.width <= 0 ? 1.0 : b.width;
    final h = b.height <= 0 ? 1.0 : b.height;
    const pad = 4.0;
    final sx = (size.width - 2 * pad) / w;
    final sy = (size.height - 2 * pad) / h;
    final scale = sx < sy ? sx : sy;
    final dx = (size.width - w * scale) / 2 - b.left * scale;
    final dy = (size.height - h * scale) / 2 - b.top * scale;
    // Two triangles per block.
    final out = Float32List(blocks.length * 12);
    var o = 0;
    for (var i = 0; i < src.length; i += 4) {
      final l = src[i] * scale + dx, t = src[i + 1] * scale + dy;
      final r = src[i + 2] * scale + dx, bt = src[i + 3] * scale + dy;
      out
        ..[o++] = l
        ..[o++] = t
        ..[o++] = r
        ..[o++] = t
        ..[o++] = l
        ..[o++] = bt
        ..[o++] = r
        ..[o++] = t
        ..[o++] = r
        ..[o++] = bt
        ..[o++] = l
        ..[o++] = bt;
    }
    _vertices?.dispose();
    _builtFor = size;
    return _vertices = ui.Vertices.raw(ui.VertexMode.triangles, out);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (blocks.length == 0) return;
    final paint = Paint();
    if (rainbow) {
      paint.shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        const [
          Color(0xFFFF4D4D),
          Color(0xFFFFB84D),
          Color(0xFFFFEE4D),
          Color(0xFF4DFF88),
          Color(0xFF4DB8FF),
          Color(0xFFB84DFF),
        ],
        const [0, 0.2, 0.4, 0.6, 0.8, 1],
      );
    } else {
      paint.color = color;
    }
    canvas.drawVertices(_build(size), BlendMode.srcOver, paint);
  }

  @override
  bool shouldRepaint(FractalBlocksPainter old) =>
      old.blocks != blocks || old.color != color || old.rainbow != rainbow;
}
