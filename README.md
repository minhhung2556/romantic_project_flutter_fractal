# Romantic Project - Flutter Fractal

Create Fractal Art in Flutter with Turtle Graphics and mathematics. Use it to build loading indicators, progress indicators, splash screens, button effects and more.

![Demo](./demo.gif)

## Features

- `TurtleGraphicsPainter`: a `CustomPainter` based on [Turtle graphics](https://en.wikipedia.org/wiki/Turtle_graphics). Move, turn (in degrees), save and restore the turtle, and draw lines or points.
- `TurtleGraphicsCollection`: ready-made arts as an extension of the painter: spiral and two-branch L-system tree. The recursive Lévy C, Dragon, Koch and Sierpiński methods are deprecated in favor of `FractalCurve`.
- `LSystem` and `FractalCurve`: a general L-system engine with ready-made Hilbert, Peano, Gosper, Dragon, Lévy C, Koch, Sierpiński and fractal plant presets, drawn by a widget that fits and animates the curve.
- `Ifs`, `StrangeAttractor`, `PointCloud` and `FractalPoints`: iterated function systems (Barnsley fern, Sierpiński, carpet, Vicsek, Koch, Dragon), the Hénon, Clifford, De Jong, Ikeda and Lorenz attractors and a sunflower spiral, drawn as one point batch.
- `BlockSet` and `FractalBlocks`: Sierpiński carpet, Vicsek fractal and Cantor set.
- `LineSet` and `FractalLines`: the times table circle (cardioid, nephroid), epicycloid, hypocycloid, spirograph, rose, Lissajous, Pythagoras tree, H-tree, Takagi curve, epitrochoid, cycloid, spirals, lemniscate, butterfly, superformula, Maurer rose, harmonograph, Apollonian gasket, Ford circles and the Farey diagram.
- `BlockSet.pascalTriangle`: Pascal's triangle modulo n. `EscapeTimeFractal` also draws Multibrot, Phoenix, Celtic and Lyapunov sets.
- `EscapeTimeFractal` and `FractalSetView`: Mandelbrot, Julia, Burning Ship, Tricorn and Newton sets, rendered off the UI thread.
- `FractalOrb`: a small animated dotted 3D orb with nine states (working, searching, solving, listening, connecting, weaving, composing, breathing, shaping), for loading and "thinking" states of AI or agent interfaces. Supports a custom color or a rainbow palette.
- `ChakraLoadingIndicator` and `SlinkyLoadingIndicator`: animated loading indicators.
- Battery friendly: every animated widget stops in the background and when the system asks for reduced motion, through [flutter_motion_gate](https://pub.dev/packages/flutter_motion_gate).
- `RomanticColor`: rainbow color lists, random colors and hex helpers.
- Math helpers: degree/radian conversion, `abs`, `factorial`.

## Platform setup

No platform setup is needed. The package is pure Dart/Flutter and runs on every platform Flutter supports.

## Usage samples

The `example` app shows a `FractalOrb` gallery, both loading indicators and a custom art. These samples cover the rest of the API.

### Show a thinking orb

```dart
const FractalOrb(
  state: FractalOrbState.composing,
  size: 64,
  semanticLabel: 'Generating the answer',
)
```

### Save battery with a motion gate

`FractalOrb`, `ChakraLoadingIndicator` and `SlinkyLoadingIndicator` stop while a surrounding [`MotionGate`](https://pub.dev/packages/flutter_motion_gate) is closed: the app is in the background, the system asks for reduced motion, or you switch it off. Without a gate they stop when the system asks for reduced motion.

```dart
MaterialApp(
  builder: (context, child) => MotionGate(child: child!),
  home: const HomePage(),
);
```

### Draw your own art

```dart
void _drawing(TurtleGraphicsPainter painter, Canvas canvas, Size size) {
  // Start at the center, then turn 45 degrees to the right.
  painter.moveToPoint(size.center(Offset.zero));
  painter.turnRight(45);

  // Draw a line forward and move the current point to its end.
  painter.drawLineForward(canvas, Paint()..color = Colors.white, 100);
}

CustomPaint(
  size: const Size(200, 200),
  painter: TurtleGraphicsPainter(onDrawing: _drawing),
)
```

### Draw a fractal with a few turtle commands

A turtle needs only `forward`, `turnLeft`, `turnRight` and, for branches, `save` and `restore`. This is a tree whose branch angle sways with an animation, with one reused `Paint` and about 500 lines per frame.

```dart
void _tree(TurtleGraphicsPainter painter, Canvas canvas, Size size) {
  final sway = math.sin(_controller.value * 2 * math.pi) * 6;
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  void branch(double length, int depth) {
    if (depth == 0) return;
    paint
      ..strokeWidth = depth * 0.5
      ..color = Color.lerp(Colors.lightGreenAccent, Colors.brown, depth / 9)!;
    painter.drawLineForward(canvas, paint, length);

    painter.save();
    painter.turnLeft(24 + sway);
    branch(length * 0.78, depth - 1);
    painter.restore();

    painter.save();
    painter.turnRight(24 - sway);
    branch(length * 0.78, depth - 1);
    painter.restore();
  }

  painter
    ..moveTo(size.width / 2, size.height - 8)
    ..setAngle(-90);
  branch(size.height * 0.2, 9);
}

CustomPaint(
  size: const Size.square(320),
  painter: TurtleGraphicsPainter(onDrawing: _tree, repaint: _controller),
)
```

`repaint` redraws the art on every animation tick without rebuilding the widget tree. The example app has a studio with four such arts (a swaying tree, a rainbow Koch snowflake, a turning star and a fern) and a depth slider that shows the line count.

The recursive `drawCCurve`, `drawDragonCurve`, `drawKochCurve` and `drawSierpinskiTriangle` are deprecated. They draw one line per segment on every paint and now throw an `ArgumentError` for depths that would freeze a frame. `FractalCurve` computes the curve once and draws it with one draw call.

### Draw a cardioid from a circle

Put points on a circle and join point `i` to point `i * multiplier`. A multiplier of 2 gives a cardioid, 3 a nephroid, and fractional values give the shapes in between.

```dart
FractalLines(
  lines: LineSet.timesTable(modulus: 300, multiplier: 2),
  size: 300,
  rainbow: true,
)

FractalLines(lines: LineSet.spirograph(outer: 8, inner: 5, pen: 6))
FractalLines(lines: LineSet.hypocycloid(cusps: 4)) // astroid
FractalLines(lines: LineSet.pythagorasTree(depth: 10))
FractalLines(lines: LineSet.hTree(depth: 9))
FractalLines(lines: LineSet.takagi())
FractalLines(lines: LineSet.maurerRose(n: 6, step: 71))
FractalLines(lines: LineSet.superformula(m: 5, n1: 0.6, n2: 1.4, n3: 1.4))
FractalLines(lines: LineSet.apollonianGasket(depth: 5))
FractalLines(lines: LineSet.apollonianGasket(symmetric: true))
FractalLines(lines: LineSet.fordCircles(maxDenominator: 40))
FractalLines(lines: LineSet.fareyDiagram(order: 12))
```

### Draw an L-system

```dart
const FractalCurve(
  system: LSystem.hilbert,
  iterations: 5,
  size: 300,
  rainbow: true,
)
```

Define your own with `LSystem(axiom:, rules:, angle:)`. `expand` throws an `ArgumentError` when the result would pass 600000 symbols. A curve above 100000 symbols is built in a background isolate, and the previous curve stays visible until the new one is ready.

### Draw points, blocks and escape-time sets

```dart
FractalPoints(cloud: Ifs.fern.generate(points: 40000), size: 300)

FractalPoints(cloud: StrangeAttractor.clifford.generate(), rainbow: true)

FractalBlocks(blocks: BlockSet.sierpinskiCarpet(4), size: 300)

FractalSetView(
  fractal: const EscapeTimeFractal(EscapeTimeType.mandelbrot),
  size: 300,
)
```

`FractalSetView` shows the whole set by default. Set `centerX`, `centerY` and `viewWidth` to zoom, and raise `maxIterations` for more detail. `Ifs.generate` and `StrangeAttractor.generate` accept up to 2,000,000 points, and `BlockSet` up to 300,000 blocks.

## Customization

### FractalOrb

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `state` | `FractalOrbState` | `FractalOrbState.working` | Animation to show: `working`, `searching`, `solving`, `listening`, `connecting`, `weaving`, `composing`, `breathing` or `shaping`. |
| `size` | `double` | `64` | Width and height of the orb. |
| `color` | `Color?` | `null` | A single ink color for the whole orb. When `null`, a neutral color that follows the theme brightness is used. |
| `rainbow` | `bool` | `false` | Paint the orb with a rainbow palette. Takes precedence over `color`. |
| `speed` | `double` | `1` | Multiplies the speed of the animation. |
| `paused` | `bool` | `false` | Freezes the current frame when `true`. |
| `semanticLabel` | `String?` | `null` | Accessibility label. Defaults to a label that describes `state`. |

The orb shows a static frame when the platform asks to disable animations.

### ChakraLoadingIndicator

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `colorCount` | `int` | `30` | Number of colors in the rainbow color list. |
| `colorAlphaValue` | `int` | `255` | Alpha value (0-255) of each color. |
| `curve` | `Curve` | `Curves.elasticInOut` | Curve of the animation. |
| `duration` | `Duration` | `Duration(seconds: 2)` | Duration of one animation cycle. |
| `circleCount` | `int` | `30` | Number of circles drawn in the spiral. |
| `circleRadius` | `double` | `40` | Radius of each circle. |
| `spiralRadius` | `double` | `20` | Radius of the spiral. |
| `deltaAlpha` | `double` | `0.1` | Angle increment applied to each step of the spiral. |
| `deltaSpiralRadius` | `double` | `2` | Radius increment applied to each step of the spiral. |

### SlinkyLoadingIndicator

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `colorCount` | `int` | `30` | Number of colors in the rainbow color list. |
| `colorAlphaValue` | `int` | `255` | Alpha value (0-255) of each color. |
| `curve` | `Curve` | `Curves.bounceIn` | Curve of the animation. |
| `duration` | `Duration` | `Duration(seconds: 2)` | Duration of one animation cycle. |
| `circleCount` | `int` | `30` | Number of circles drawn in the spiral. |
| `circleRadius` | `double` | `40` | Radius of each circle. |
| `spiralRadius` | `double` | `20` | Radius of the spiral. |
| `startAngle` | `double` | `-180` | Angle in degrees where the drawing starts. |
| `deltaAlpha` | `double` | `0.2` | Angle increment applied to each step of the spiral. |
| `deltaSpiralRadius` | `double` | `1` | Radius increment applied to each step of the spiral. |

## Development environment

```
Flutter 3.50.1 (channel stable), Dart 3.14.0
```

Requires Flutter >= 3.47.0. This package uses [`material_ui`](https://pub.dev/packages/material_ui) instead of `package:flutter/material.dart`. If your app still imports `package:flutter/material.dart`, see the [migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).
