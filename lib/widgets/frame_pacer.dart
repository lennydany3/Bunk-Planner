import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Runs an animation at its own pace.
///
/// A ticker asks for every screen refresh. Most dot effects need only about 12
/// a second, so between frames this waits without waking the screen. In the
/// background no frames come, so it stops by itself.
class FramePacer {
  FramePacer(this._onFrame);

  /// Called with the running time in milliseconds. Returns how long to wait
  /// for the next call, [Duration.zero] for the next screen refresh, or null
  /// to stop until [wake].
  final Duration? Function(double nowMs) _onFrame;

  // Time spent in the background does not count.
  static const _longestStep = 250.0;

  double _now = 0;
  Duration? _last;
  Timer? _timer;
  int? _callback;
  bool _active = false;

  bool get active => _active;

  set active(bool value) {
    if (value == _active) return;
    _active = value;
    if (value) {
      wake();
    } else {
      _cancel();
      _last = null;
    }
  }

  /// Asks for a frame as soon as possible.
  void wake() {
    if (!_active) return;
    _timer?.cancel();
    _timer = null;
    _callback ??= SchedulerBinding.instance.scheduleFrameCallback(_frame);
  }

  void _frame(Duration stamp) {
    _callback = null;
    final last = _last;
    if (last != null) {
      final step = (stamp - last).inMicroseconds / 1000;
      _now += step.clamp(0, _longestStep);
    }
    _last = stamp;
    final wait = _onFrame(_now);
    if (!_active || _callback != null) return;
    if (wait == null) {
      _last = null;
    } else if (wait == Duration.zero) {
      wake();
    } else {
      _timer = Timer(wait, wake);
    }
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    if (_callback case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    _callback = null;
  }

  void dispose() {
    _active = false;
    _cancel();
  }
}

/// Connects a [FramePacer] to a widget: it pauses on hidden routes and tabs,
/// and knows about reduced motion and scrolling out of view.
mixin PacedState<T extends StatefulWidget> on State<T> {
  late final FramePacer pacer = FramePacer(onFrame);

  /// How often to check whether the widget has scrolled back into view.
  static const offScreenWait = Duration(milliseconds: 200);

  /// The system asked for reduced motion.
  bool still = false;

  /// See [FramePacer].
  Duration? onFrame(double nowMs);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    still = MediaQuery.disableAnimationsOf(context);
    pacer
      ..active = TickerMode.valuesOf(context).enabled
      ..wake();
  }

  bool get isOnScreen {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final view = View.of(context);
    final screen = Offset.zero & view.physicalSize / view.devicePixelRatio;
    return screen.overlaps(box.localToGlobal(Offset.zero) & box.size);
  }

  @override
  void dispose() {
    pacer.dispose();
    super.dispose();
  }
}
