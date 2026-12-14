import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics/escape_time.dart';

class _RenderArgs {
  final EscapeTimeFractal fractal;
  final int width, height;
  final double centerX, centerY, viewWidth;

  const _RenderArgs(
    this.fractal,
    this.width,
    this.height,
    this.centerX,
    this.centerY,
    this.viewWidth,
  );
}

Uint8List _renderEntry(_RenderArgs a) => a.fractal.render(
  width: a.width,
  height: a.height,
  centerX: a.centerX,
  centerY: a.centerY,
  viewWidth: a.viewWidth,
);

/// Shows an [EscapeTimeFractal] (Mandelbrot, Julia, Burning Ship, Tricorn,
/// Newton).
///
/// The image is computed off the UI thread. While a new view is computed, the
/// previous image stays visible. The view defaults to the whole set; set
/// [centerX], [centerY] and [viewWidth] to zoom.
class FractalSetView extends StatefulWidget {
  /// The fractal to draw.
  final EscapeTimeFractal fractal;

  /// Width and height of the widget.
  final double size;

  /// The view center. Defaults to the center of [EscapeTimeFractal.defaultView].
  final double? centerX, centerY;

  /// How many units the view spans across. Defaults to the whole set.
  final double? viewWidth;

  /// Image pixels per logical pixel. Lower values render faster and look
  /// softer.
  final double quality;

  /// Accessibility label.
  final String? semanticLabel;

  /// Create a [FractalSetView].
  const FractalSetView({
    super.key,
    required this.fractal,
    this.size = 240,
    this.centerX,
    this.centerY,
    this.viewWidth,
    this.quality = 1,
    this.semanticLabel,
  }) : assert(size > 0),
       assert(quality > 0 && quality <= 4);

  @override
  State<FractalSetView> createState() => _FractalSetViewState();
}

class _FractalSetViewState extends State<FractalSetView> {
  ui.Image? _image;
  int _generation = 0;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(FractalSetView old) {
    super.didUpdateWidget(old);
    if (old.fractal != widget.fractal ||
        old.size != widget.size ||
        old.centerX != widget.centerX ||
        old.centerY != widget.centerY ||
        old.viewWidth != widget.viewWidth ||
        old.quality != widget.quality) {
      _render();
    }
  }

  Future<void> _render() async {
    final generation = ++_generation;
    final fractal = widget.fractal;
    final (cx, cy, vw) = fractal.defaultView;
    final pixels = (widget.size * widget.quality).round().clamp(8, 2000);
    final bytes = await compute(
      _renderEntry,
      _RenderArgs(
        fractal,
        pixels,
        pixels,
        widget.centerX ?? cx,
        widget.centerY ?? cy,
        widget.viewWidth ?? vw,
      ),
    );
    if (_disposed || generation != _generation) return;
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      bytes,
      pixels,
      pixels,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final image = await completer.future;
    if (_disposed || generation != _generation) {
      image.dispose();
      return;
    }
    final previous = _image;
    setState(() => _image = image);
    previous?.dispose();
  }

  @override
  void dispose() {
    _disposed = true;
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel ?? 'Fractal set',
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: _image == null
              ? null
              : RawImage(
                  image: _image,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                ),
        ),
      ),
    );
  }
}
