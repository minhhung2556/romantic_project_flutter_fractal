import 'package:flutter/scheduler.dart';
import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

bool get _ticking => SchedulerBinding.instance.transientCallbackCount > 0;

CustomPaint _paint(WidgetTester tester, Type indicator) => tester.widget(
  find.descendant(
    of: find.byType(indicator),
    matching: find.byType(CustomPaint),
  ),
);

void main() {
  for (final entry in <(String, Type, Widget Function(Key?, Duration))>[
    (
      'ChakraLoadingIndicator',
      ChakraLoadingIndicator,
      (key, d) => ChakraLoadingIndicator(key: key, duration: d),
    ),
    (
      'SlinkyLoadingIndicator',
      SlinkyLoadingIndicator,
      (key, d) => SlinkyLoadingIndicator(key: key, duration: d),
    ),
  ]) {
    final (name, type, build) = entry;

    group(name, () {
      testWidgets('renders a custom paint sized by its radii', (tester) async {
        await tester.pumpWidget(_wrap(build(null, const Duration(seconds: 2))));
        final paint = _paint(tester, type);
        expect(paint.painter, isA<TurtleGraphicsPainter>());
        expect(paint.size, const Size.fromRadius(60));
        expect(tester.takeException(), isNull);
      });

      testWidgets('animates over time without errors', (tester) async {
        await tester.pumpWidget(_wrap(build(null, const Duration(seconds: 1))));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('restarts when the widget is updated', (tester) async {
        await tester.pumpWidget(_wrap(build(null, const Duration(seconds: 1))));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(_wrap(build(null, const Duration(seconds: 3))));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(type), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('stops while a MotionGate is closed and resumes', (
        tester,
      ) async {
        Widget app(bool enabled) => MaterialApp(
          home: MotionGate(
            enabled: enabled,
            child: Scaffold(
              body: Center(child: build(null, const Duration(seconds: 1))),
            ),
          ),
        );

        await tester.pumpWidget(app(true));
        await tester.pump(const Duration(milliseconds: 300));
        expect(_ticking, isTrue);

        await tester.pumpWidget(app(false));
        await tester.pump();
        expect(_ticking, isFalse);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(app(true));
        await tester.pump(const Duration(milliseconds: 100));
        expect(_ticking, isTrue);
      });

      testWidgets('shows a still frame when animations are disabled', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: Center(child: build(null, const Duration(seconds: 1))),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(_ticking, isFalse);
        expect(find.byType(type), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('disposes its animation when removed', (tester) async {
        await tester.pumpWidget(_wrap(build(null, const Duration(seconds: 1))));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(_wrap(const SizedBox.shrink()));
        // No pending ticker may remain after removal.
        await tester.pump(const Duration(seconds: 2));
        expect(find.byType(type), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('custom parameters are applied', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ChakraLoadingIndicator(
          circleRadius: 10,
          spiralRadius: 5,
          colorCount: 8,
        ),
      ),
    );
    expect(
      _paint(tester, ChakraLoadingIndicator).size,
      const Size.fromRadius(15),
    );

    await tester.pumpWidget(
      _wrap(const SlinkyLoadingIndicator(circleRadius: 12, spiralRadius: 8)),
    );
    expect(
      _paint(tester, SlinkyLoadingIndicator).size,
      const Size.fromRadius(20),
    );
  });
}
