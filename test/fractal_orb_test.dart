import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

FractalOrbPainter _painter(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(FractalOrb),
      matching: find.byType(CustomPaint),
    ),
  );
  return paint.painter! as FractalOrbPainter;
}

void main() {
  group('FractalOrb', () {
    for (final state in FractalOrbState.values) {
      testWidgets('renders and animates $state', (tester) async {
        await tester.pumpWidget(_wrap(FractalOrb(state: state)));
        expect(find.byType(FractalOrb), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('uses the requested size', (tester) async {
      await tester.pumpWidget(_wrap(const FractalOrb(size: 40)));
      expect(tester.getSize(find.byType(FractalOrb)), const Size(40, 40));
    });

    testWidgets('advances the phase and scales it by speed', (tester) async {
      await tester.pumpWidget(_wrap(const FractalOrb(speed: 2)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, closeTo(2, 0.05));
    });

    testWidgets('freezes when paused and resumes', (tester) async {
      await tester.pumpWidget(_wrap(const FractalOrb(paused: true)));
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, 0);

      await tester.pumpWidget(_wrap(const FractalOrb()));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, greaterThan(0.5));
    });

    testWidgets('does not animate when animations are disabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const FractalOrb(), disableAnimations: true),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, 0);
    });

    testWidgets('exposes a semantic label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(const FractalOrb(semanticLabel: 'Searching docs')),
      );
      expect(find.bySemanticsLabel('Searching docs'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('default semantic label describes the state', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(const FractalOrb(state: FractalOrbState.bloom)),
      );
      expect(find.bySemanticsLabel('Generating'), findsOneWidget);
      handle.dispose();
    });
  });

  group('FractalOrbPainter', () {
    test('repaints only when its inputs change', () {
      final phase = ValueNotifier<double>(0);
      final a = FractalOrbPainter(state: FractalOrbState.spiral, phase: phase);
      expect(
        a.shouldRepaint(
          FractalOrbPainter(state: FractalOrbState.spiral, phase: phase),
        ),
        isFalse,
      );
      expect(
        a.shouldRepaint(
          FractalOrbPainter(state: FractalOrbState.bloom, phase: phase),
        ),
        isTrue,
      );
      expect(
        a.shouldRepaint(
          FractalOrbPainter(
            state: FractalOrbState.spiral,
            phase: phase,
            color: Colors.red,
          ),
        ),
        isTrue,
      );
    });
  });
}
