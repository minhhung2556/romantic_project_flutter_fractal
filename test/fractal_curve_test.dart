import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:flutter_test/flutter_test.dart';

bool get _ticking => SchedulerBinding.instance.transientCallbackCount > 0;

Widget _wrap(Widget child, {bool disableAnimations = false}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: child,
  ),
);

void main() {
  testWidgets('draws every preset without errors', (tester) async {
    for (final system in [
      LSystem.koch,
      LSystem.kochSnowflake,
      LSystem.levyC,
      LSystem.dragon,
      LSystem.sierpinskiTriangle,
      LSystem.sierpinskiArrowhead,
      LSystem.gosper,
      LSystem.hilbert,
      LSystem.peano,
      LSystem.plant,
    ]) {
      await tester.pumpWidget(
        _wrap(FractalCurve(system: system, iterations: 2, rainbow: true)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('animates while drawing, then settles', (tester) async {
    await tester.pumpWidget(_wrap(const FractalCurve(system: LSystem.dragon)));
    expect(_ticking, isTrue);
    await tester.pumpAndSettle();
    expect(_ticking, isFalse);
  });

  testWidgets('shows the finished curve at once with a zero duration', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const FractalCurve(system: LSystem.dragon, drawDuration: Duration.zero),
      ),
    );
    expect(_ticking, isFalse);
  });

  testWidgets('does not animate when the system reduces motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const FractalCurve(system: LSystem.dragon),
        disableAnimations: true,
      ),
    );
    expect(_ticking, isFalse);
  });

  testWidgets('stops while a motion gate is closed and resumes', (
    tester,
  ) async {
    Widget build(bool enabled) => _wrap(
      MotionGate(
        enabled: enabled,
        child: const FractalCurve(system: LSystem.dragon),
      ),
    );
    await tester.pumpWidget(build(true));
    expect(_ticking, isTrue);
    await tester.pumpWidget(build(false));
    await tester.pump();
    expect(_ticking, isFalse);
    await tester.pumpWidget(build(true));
    await tester.pump();
    expect(_ticking, isTrue);
  });

  testWidgets('redraws when the iteration count changes', (tester) async {
    await tester.pumpWidget(
      _wrap(const FractalCurve(system: LSystem.hilbert, iterations: 2)),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _wrap(const FractalCurve(system: LSystem.hilbert, iterations: 3)),
    );
    expect(_ticking, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a large curve is built in the background and then shown', (
    tester,
  ) async {
    // Dragon at 17 iterations has more symbols than the background threshold.
    expect(LSystem.dragon.estimateSymbols(17), greaterThan(100000));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        _wrap(
          const FractalCurve(
            system: LSystem.dragon,
            iterations: 17,
            drawDuration: Duration.zero,
          ),
        ),
      );
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
        if (_hasCurvePainter(tester)) break;
      }
    });
    expect(_hasCurvePainter(tester), isTrue);
  });
}

bool _hasCurvePainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .any((p) => p.painter is FractalCurvePainter);
