import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('FractalPoints draws an IFS and finishes', (tester) async {
    await tester.pumpWidget(
      _wrap(FractalPoints(cloud: Ifs.fern.generate(points: 2000))),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    expect(find.byType(FractalPoints), findsOneWidget);
  });

  testWidgets('FractalPoints renders every attractor and phyllotaxis', (
    tester,
  ) async {
    for (final attractor in [
      StrangeAttractor.henon,
      StrangeAttractor.clifford,
      StrangeAttractor.deJong,
      StrangeAttractor.ikeda,
      StrangeAttractor.lorenz,
    ]) {
      await tester.pumpWidget(
        _wrap(
          FractalPoints(cloud: attractor.generate(points: 1000), rainbow: true),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
    }
    await tester.pumpWidget(
      _wrap(FractalPoints(cloud: PointCloud.phyllotaxis(500))),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('FractalPoints shows the finished picture on reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        FractalPoints(cloud: Ifs.fern.generate(points: 500)),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('FractalBlocks renders carpet, vicsek and cantor', (
    tester,
  ) async {
    for (final blocks in [
      BlockSet.sierpinskiCarpet(3),
      BlockSet.vicsek(3),
      BlockSet.cantor(5),
    ]) {
      await tester.pumpWidget(_wrap(FractalBlocks(blocks: blocks)));
      await tester.pumpWidget(
        _wrap(FractalBlocks(blocks: blocks, rainbow: true)),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('FractalSetView produces an image', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        _wrap(
          const FractalSetView(
            fractal: EscapeTimeFractal(EscapeTimeType.mandelbrot),
            size: 64,
          ),
        ),
      );
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
        if (find.byType(RawImage).evaluate().isNotEmpty &&
            tester.widget<RawImage>(find.byType(RawImage)).image != null) {
          break;
        }
      }
    });
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });
}
