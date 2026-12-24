import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/dot_tone.dart';
import '../utils/dot_math.dart';
import '../utils/slide_bar_frame.dart';
import 'frame_pacer.dart';
import 'pixel_image.dart';
import 'slide_bar_painter.dart';
import 'tap_target.dart';

/// Slide the white handle to the end to run [onSlid]. The bar fills up first.
class SlideBar extends StatefulWidget {
  const SlideBar({
    super.key,
    required this.label,
    required this.tone,
    required this.onSlid,
  });

  static const height = 56.0;

  final String label;
  final DotTone tone;
  final VoidCallback onSlid;

  @override
  State<SlideBar> createState() => _SlideBarState();
}

class _SlideBarState extends State<SlideBar> with PacedState {
  static const _steadyGap = Duration(milliseconds: 66);
  static const _idealCell = 2.0;
  static const _endPoint = 0.995;

  /// Never hold the action back longer than this for a slow screen.
  static const _longestFinishMs = 1000.0;

  final _dots = PixelImage();
  final _handle = ValueNotifier(const SlideHandle(position: 0, left: 0));
  Uint32List _pixels = Uint32List(0);
  double _width = 0;
  CellGrid? _grid;

  double _position = 0;
  double _target = 0;
  double _dragFrom = 0;
  bool _dragging = false;
  bool _finishing = false;
  double? _finishStart;
  bool _drewFull = false;
  bool _drewOnce = false;
  bool _hopping = false;
  double? _hopStart;
  double _lastFrame = 0;

  double get _travel => math.max(1, _width - SlideBar.height);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Leaving the page must not lose a slide that was already completed.
    if (_finishing && !pacer.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _finishing) _runAction();
      });
    }
  }

  @override
  void didUpdateWidget(SlideBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    pacer.wake();
  }

  void _grab(DragStartDetails details) {
    if (_finishing) return;
    HapticFeedback.lightImpact();
    _dragging = true;
    _hopping = false;
    _dragFrom = details.localPosition.dx;
    pacer.wake();
  }

  void _drag(DragUpdateDetails details) {
    if (!_dragging) return;
    _target = ((details.localPosition.dx - _dragFrom) / _travel).clamp(0, 1);
    if (_target >= _endPoint) {
      // At the end it completes by itself, without waiting for the finger.
      _dragging = false;
      _finish();
      return;
    }
    pacer.wake();
  }

  void _release() {
    if (!_dragging) return;
    _dragging = false;
    if (_target > slideDonePoint) {
      _finish();
    } else {
      _target = 0;
      pacer.wake();
    }
  }

  void _hop() {
    if (_finishing || still) return;
    _hopping = true;
    _hopStart = null;
    pacer.wake();
  }

  void _finish() {
    if (_finishing) return;
    HapticFeedback.mediumImpact();
    _finishing = true;
    _finishStart = null;
    _drewFull = false;
    _target = 1;
    pacer.wake();
  }

  void _runAction() {
    _finishing = false;
    _finishStart = null;
    _position = _target = 0;
    widget.onSlid();
  }

  @override
  Duration? onFrame(double nowMs) {
    final grid = _grid;
    if (grid == null) return null;
    // A completed slide always runs, even if it scrolled out of view.
    // So does the first drawing: a page may be about to slide in.
    if (!_finishing && _drewOnce && !isOnScreen) {
      return PacedState.offScreenWait;
    }

    final step = math.min(0.05, (nowMs - _lastFrame) / 1000);
    _lastFrame = nowMs;
    if (still) {
      _position = _target;
      _hopping = false;
    } else {
      final pull = math.min(1, step * (_dragging ? 40 : 13));
      _position += (_target - _position) * pull;
    }

    var fill = 0.0;
    if (_finishing) {
      final since = nowMs - (_finishStart ??= nowMs);
      fill = math.min(1, since / slideFillMs);
      final seenFull = _drewFull && !_dots.isBusy;
      if (still ||
          (since > slideFinishMs && seenFull) ||
          since > _longestFinishMs) {
        _runAction();
        // The full bar stays until the next frame, so a page that slides
        // away takes it along.
        return mounted ? Duration.zero : null;
      }
    }
    var hop = 0.0;
    if (_hopping) {
      final since = nowMs - (_hopStart ??= nowMs);
      hop = slideHop(since / 1000);
      if (since >= 900) _hopping = false;
    }

    final left = math.min(_position * _travel + hop, _travel);
    _handle.value = SlideHandle(position: _position, left: left);
    if (!_dots.isBusy) {
      drawSlideDots(
        _pixels,
        width: grid.columns,
        height: grid.rows,
        color: widget.tone.pixel,
        seconds: still ? 0 : nowMs / 1000,
        position: _position,
        handleColumn: (left + SlideBar.height / 2) / grid.cellSize,
        fill: fill,
      );
      _dots.show(_pixels, grid.columns, grid.rows);
      _drewOnce = true;
      if (fill >= 1) _drewFull = true;
    } else if (still) {
      return Duration.zero;
    }
    if (still) return null;
    final fast =
        _dragging ||
        _finishing ||
        _hopping ||
        (_position - _target).abs() > 0.002;
    return fast ? Duration.zero : _steadyGap;
  }

  void _resize(double width, double ratio) {
    final grid = CellGrid.fit(
      width: width,
      height: SlideBar.height,
      idealCell: _idealCell,
      devicePixelRatio: ratio,
    );
    _width = width;
    if (grid == _grid) return;
    _grid = grid;
    _pixels = Uint32List(grid.columns * grid.rows);
    pacer.wake();
  }

  @override
  void dispose() {
    _dots.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    return TapTarget(
      semanticLabel: widget.label,
      onActivate: _finish,
      onTap: _hop,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: _grab,
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: (_) => _release(),
        onHorizontalDragCancel: _release,
        child: SizedBox(
          height: SlideBar.height,
          child: RepaintBoundary(
            child: LayoutBuilder(
              builder: (context, constraints) {
                _resize(constraints.maxWidth, ratio);
                return CustomPaint(
                  size: Size(constraints.maxWidth, SlideBar.height),
                  painter: SlideBarPainter(
                    dots: _dots,
                    handle: _handle,
                    cellSize: _grid!.cellSize,
                    devicePixelRatio: ratio,
                    label: widget.label,
                    textScaler: scaler,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
