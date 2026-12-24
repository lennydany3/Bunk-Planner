import 'package:flutter/scheduler.dart';

/// Counts slow frames. Only meaningful in profile mode on a real phone.
class FrameReport {
  final _build = <double>[];
  final _raster = <double>[];
  bool _running = false;

  void start() {
    _build.clear();
    _raster.clear();
    if (_running) return;
    _running = true;
    SchedulerBinding.instance.addTimingsCallback(_add);
  }

  void stop() {
    if (!_running) return;
    _running = false;
    SchedulerBinding.instance.removeTimingsCallback(_add);
  }

  void _add(List<FrameTiming> timings) {
    for (final t in timings) {
      _build.add(t.buildDuration.inMicroseconds / 1000);
      _raster.add(t.rasterDuration.inMicroseconds / 1000);
    }
  }

  /// [refreshRate] in frames a second.
  String describe(double refreshRate) {
    if (_build.isEmpty) return 'No frames measured.';
    final hz = refreshRate > 0 ? refreshRate : 60;
    final budget = 1000 / hz;
    var late = 0;
    for (var i = 0; i < _build.length; i++) {
      if (_build[i] > budget || _raster[i] > budget) late++;
    }
    String worst(List<double> times) =>
        times.reduce((a, b) => a > b ? a : b).toStringAsFixed(1);
    return '$late of ${_build.length} frames late '
        '(${hz.round()} Hz, ${budget.toStringAsFixed(1)} ms each). '
        'Slowest: build ${worst(_build)} ms, raster ${worst(_raster)} ms.';
  }
}
