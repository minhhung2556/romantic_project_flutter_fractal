import 'package:flutter/widgets.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';

/// Tells a [State] whether its animation may run.
///
/// When a [MotionGate] is above the widget, the gate decides: it closes while
/// the app is in the background, when the system asks for reduced motion, or
/// when the app switches it off. Without a gate, the system reduce motion
/// setting alone decides, so the widgets stay calm with no setup.
mixin MotionAwareState<T extends StatefulWidget> on MotionGateAwareState<T> {
  bool _hasGate = false;
  bool _systemReduceMotion = false;

  /// Whether the animation may run now.
  bool get motionAllowed => _hasGate ? isMotionActive : !_systemReduceMotion;

  /// Called after [motionAllowed] may have changed. Must not call `setState`.
  @protected
  void onMotionAllowedChanged();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasGate = MotionGate.maybeStateOf(context) != null;
    _systemReduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    onMotionAllowedChanged();
  }

  @override
  void onMotionGateChanged(MotionGateState previous, MotionGateState current) {
    onMotionAllowedChanged();
  }
}
