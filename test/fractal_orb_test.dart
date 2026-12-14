import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:ui';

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

    testWidgets('stops while a MotionGate is closed and resumes', (
      tester,
    ) async {
      Widget app(bool enabled) => MaterialApp(
        home: MotionGate(
          enabled: enabled,
          child: const Scaffold(body: Center(child: FractalOrb())),
        ),
      );

      await tester.pumpWidget(app(false));
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, 0);

      await tester.pumpWidget(app(true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, greaterThan(0.5));
    });

    testWidgets('a gate that ignores reduced motion keeps the orb running', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const MotionGate(
              policy: MotionGatePolicy(pauseOnReduceMotion: false),
              child: Scaffold(body: Center(child: FractalOrb())),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_painter(tester).phase.value, greaterThan(0.5));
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
        _wrap(const FractalOrb(state: FractalOrbState.composing)),
      );
      expect(find.bySemanticsLabel('Composing'), findsOneWidget);
      handle.dispose();
    });
  });

  group('FractalOrbPainter', () {
    for (final state in FractalOrbState.values) {
      for (final rainbow in [false, true]) {
        test('paints $state at several phases (rainbow: $rainbow)', () {
          final phase = ValueNotifier<double>(0);
          final painter = FractalOrbPainter(
            state: state,
            phase: phase,
            rainbow: rainbow,
          );
          for (final t in [0.0, 0.7, 2.3, 9.1, 40.0]) {
            phase.value = t;
            final recorder = PictureRecorder();
            painter.paint(Canvas(recorder), const Size.square(64));
            recorder.endRecording().dispose();
          }
        });
      }
    }

    test('repaints only when its inputs change', () {
      final phase = ValueNotifier<double>(0);
      final a = FractalOrbPainter(state: FractalOrbState.working, phase: phase);
      expect(
        a.shouldRepaint(
          FractalOrbPainter(state: FractalOrbState.working, phase: phase),
        ),
        isFalse,
      );
      expect(
        a.shouldRepaint(
          FractalOrbPainter(state: FractalOrbState.composing, phase: phase),
        ),
        isTrue,
      );
      expect(
        a.shouldRepaint(
          FractalOrbPainter(
            state: FractalOrbState.working,
            phase: phase,
            color: Colors.red,
          ),
        ),
        isTrue,
      );
    });
  });
}
