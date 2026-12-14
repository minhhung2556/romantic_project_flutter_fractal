## [3.4.0] - 15/12/2026

* Add `PointCloud` and `FractalPoints`: draw large point sets with one draw call, with an optional rainbow gradient and a reveal animation that stops with `MotionGate` and shows the finished picture on reduced motion.
* Add `Ifs`: iterated function systems drawn by the chaos game, with Barnsley fern, Sierpiński triangle, Sierpiński carpet, Vicsek, Koch and Dragon presets.
* Add `StrangeAttractor`: Hénon, Clifford, De Jong, Ikeda and Lorenz attractors.
* Add `PointCloud.phyllotaxis`: a sunflower spiral from the golden angle.
* Add `BlockSet` and `FractalBlocks`: Sierpiński carpet, Vicsek fractal and Cantor set drawn as one triangle batch.
* Add `EscapeTimeFractal` and `FractalSetView`: Mandelbrot, Julia, Burning Ship, Tricorn and Newton sets with smooth coloring, rendered off the UI thread, with zoom and iteration control.
* Add `LineSet` and `FractalLines`: the times table circle (a cardioid at multiplier 2, a nephroid at 3), cardioid, limaçon, nephroid, epicycloid, hypocycloid (astroid), spirograph, rose and Lissajous figures, drawn as one line batch with a reveal animation that stops with `MotionGate`.
* Add `LineSet` curves related to the cardioid: epitrochoid, cycloid, Archimedean and logarithmic spirals, involute of a circle, lemniscate, butterfly curve, superformula, Maurer rose and harmonograph.
* Add `LineSet.apollonianGasket` (classic and symmetric start), `LineSet.fordCircles` and `LineSet.fareyDiagram`: circle packings built from Descartes' circle theorem and from fractions.
* Add variants: `BlockSet.vicsekCross` and `BlockSet.cantorDust`; the `LSystem` presets `kochAntiSnowflake`, `quadraticKochIsland`, `terdragon`, `moore` and `sierpinskiCurve`; the multicorn and magnet sets in `EscapeTimeType`; and `EscapeTimeFractal.lyapunovSequence` to change the Lyapunov pattern.
* Add `LineSet.pythagorasTree`, `LineSet.hTree` and `LineSet.takagi` (blancmange curve), `BlockSet.pascalTriangle` (Pascal's triangle modulo n) and the `LSystem.minkowskiSausage` preset.
* Add the Multibrot, Phoenix, Celtic and Lyapunov sets to `EscapeTimeType`, with `EscapeTimeFractal.power` for the Multibrot exponent.
* Add `TurtleGraphicsPainter.save` and `restore` to branch without tracking the position and angle by hand.
* Deprecate the recursive `drawCCurve`, `drawDragonCurve`, `drawKochCurve` and `drawSierpinskiTriangle` in favor of `FractalCurve`, and make all recursive turtle methods throw an `ArgumentError` for depths that would freeze a frame.
* `FractalCurve` builds curves above 100000 symbols in a background isolate and keeps the previous curve on screen meanwhile. Add `LSystem.estimateSymbols`.
* Add tests for the new math and widgets.
* Example: galleries with pickers, level, iteration and zoom controls, and a circle and cardioid gallery, a turtle studio with a swaying tree, a rainbow Koch snowflake, a turning star and a fern.

## [3.3.0] - 14/12/2026

* Add `LSystem`: a general Lindenmayer system with brackets, move symbols and an expansion limit, plus presets for Koch, Koch snowflake, Lévy C, Dragon, Sierpiński triangle, Sierpiński arrowhead, Gosper, Hilbert, Peano and a fractal plant.
* Add `FractalCurve` and `FractalCurvePainter`: draw an `LSystem` fitted to its box with one draw call, with an optional rainbow gradient and a draw-in animation that stops with `MotionGate`.
* Add tests for the L-system geometry and the widget.
* Example: a curve gallery with a preset picker and an iteration slider.

## [3.2.0] - 14/12/2026

* Add support for `flutter_motion_gate`: `FractalOrb`, `ChakraLoadingIndicator` and `SlinkyLoadingIndicator` stop while a surrounding `MotionGate` is closed (app in the background, reduced motion or a manual switch) to save battery. Without a gate, they stop when the system asks for reduced motion.
* Behavior change: `ChakraLoadingIndicator` and `SlinkyLoadingIndicator` now show a still frame when the system asks for reduced motion.
* Improve performance of `ChakraLoadingIndicator` and `SlinkyLoadingIndicator`: no widget rebuild per frame, a `RepaintBoundary`, reused paints, and Chakra dots drawn in one call per color.
* `ChakraLoadingIndicator` rotation now depends on time instead of on the number of painted frames.
* Improve performance of the `FractalOrb` connecting state by computing its network once.
* Add the optional `repaint` parameter to `TurtleGraphicsPainter`.
* Add widget tests for the motion gate.
* Example: the pause button now closes a `MotionGate` around the whole page.

## [3.1.0] - 10/12/2026

* Add `FractalOrb`, an animated dotted 3D orb with nine states (`FractalOrbState`), `size`, `color`, `rainbow`, `speed`, `paused` and `semanticLabel`. It shows a static frame when animations are disabled.
* Add `FractalOrbPainter`.
* Add widget tests for `FractalOrb`.
* Example: add a `FractalOrb` gallery with speed, color and pause controls.

## [3.0.0] - 10/12/2026

* [Breaking changes] Migrate to `material_ui`. Requires Flutter >=3.47.0 and Dart ^3.13.0.
* [Breaking changes] `TurtleGraphicsPainter.onDrawing` is now typed as `void Function(TurtleGraphicsPainter, Canvas, Size)`. `currentAngle` returns `double` and `currentPoint` returns `Offset`.
* `RomanticColor.fromHex` no longer prints errors; it returns `Colors.transparent` for invalid input.
* Fix `RomanticColor.rainbowColorList` for alpha values below 16.
* Replace deprecated `Color` channel getters in `RomanticColor.toHex`.
* Add documentation for the public API of the loading indicators.
* Add unit and widget tests.
* Example: new example app with a custom art, standardized Android/iOS/web projects, upgraded Gradle 9.5.0, AGP 9.3.1 and Kotlin 2.4.20.
* Rewrite the README.

## [2.0.0] - 03/06/2022

* [Breaking changes] New implementation for Turtle Graphics.
* Example for making a fractal art by using TurtleGraphicsPainter.
* Create ChakraLoadingIndicator.
* Create SlinkyLoadingIndicator.

## [1.1.0] - 25/05/2022

* Migrate to flutter 3.0.1.

## [1.0.0] - 29/06/2021

* First release version.
