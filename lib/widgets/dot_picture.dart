import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../services/clip_loader.dart';
import '../services/text_mask.dart';
import '../theme/dot_tone.dart';
import '../utils/dot_math.dart';
import '../utils/dot_renderer.dart';
import '../utils/dot_scene.dart';
import '../utils/dot_sources.dart';
import 'frame_pacer.dart';
import 'pixel_image.dart';

/// A moving picture made of dots. Give it another [scene] or [tone] and the
/// old picture breaks into squares and rebuilds as the new one.
///
/// Fills the space it gets. Keep one alive across screens that share it.
class DotPicture extends StatefulWidget {
  const DotPicture({
    super.key,
    required this.scene,
    required this.tone,
    required this.semanticLabel,
    this.eatenEdge = true,
    this.idealCell = 1.5,
  });

  final DotScene scene;
  final DotTone tone;

  /// Null when text next to the picture already says the same.
  final String? semanticLabel;

  /// Whether squares are missing along the bottom.
  final bool eatenEdge;

  /// Dot size in the design, before it is fitted to whole screen pixels.
  final double idealCell;

  @override
  State<DotPicture> createState() => _DotPictureState();
}

typedef _View = ({DotSource source, int color});

class _DotPictureState extends State<DotPicture> with PacedState {
  static const _changingGapMs = 24.0;
  static const _steadyGap = Duration(milliseconds: 82);

  final _image = PixelImage();
  CellGrid? _grid;
  DotRenderer? _renderer;
  _View? _view;
  _View? _oldView;
  double? _changeStart;
  double _lastDraw = double.negativeInfinity;
  int _request = 0;
  bool _changed = false;

  @override
  void didUpdateWidget(DotPicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eatenEdge != widget.eatenEdge) _makeRenderer();
    if (oldWidget.scene != widget.scene || oldWidget.tone != widget.tone) {
      _changed = true; // Loaded in build, once the size is known.
    }
  }

  void _update(CellGrid grid) {
    final first = _grid == null, resized = grid != _grid;
    if (!resized && !_changed) return;
    final animate = first || _changed;
    _changed = false;
    _grid = grid;
    if (resized) _makeRenderer();
    _load(animate: animate);
  }

  void _makeRenderer() {
    final grid = _grid;
    if (grid == null) return;
    _renderer = DotRenderer(
      grid.columns,
      grid.rows,
      eatenEdge: widget.eatenEdge,
    );
    pacer.wake();
  }

  /// Gets the new scene ready. The old one keeps playing until then.
  Future<void> _load({required bool animate}) async {
    final grid = _grid;
    if (grid == null) return;
    final request = ++_request;
    final color = widget.tone.pixel;
    final source = _source(widget.scene, grid);
    if (source is DotSource) {
      _show((source: source, color: color), animate: animate && _view != null);
      return;
    }
    final loaded = await source;
    if (!mounted || request != _request) return;
    _show((source: loaded, color: color), animate: animate);
  }

  FutureOr<DotSource> _source(DotScene scene, CellGrid grid) => switch (scene) {
    ClipScene(:final clip) => switch (ClipLoader.cached(clip)) {
      final frames? => ClipSource(frames),
      null => ClipLoader.load(clip).then(ClipSource.new),
    },
    TextScene(:final text) => drawTextMask(
      text,
      grid.columns,
      grid.rows,
    ).then(TextSource.new),
    SemesterScene() => SemesterSource(
      attended: scene.attended,
      held: scene.held,
      total: scene.total,
      recorded: scene.recorded,
    ),
    QrScene(:final rows) => QrSource(rows),
  };

  void _show(_View view, {required bool animate}) {
    if (animate && !still) {
      // The very first picture builds itself out of a plain wave of dots.
      _oldView = _view ?? (source: TextSource(Uint8List(0)), color: view.color);
    } else {
      _oldView = null;
    }
    _changeStart = null;
    _lastDraw = double.negativeInfinity;
    _view = view;
    pacer.wake();
  }

  @override
  Duration? onFrame(double nowMs) {
    final view = _view, renderer = _renderer;
    if (view == null || renderer == null) return null;
    if (!isOnScreen) return PacedState.offScreenWait;
    if (_image.isBusy) return Duration.zero;
    if (still) _oldView = null;

    final changing = _oldView != null;
    if (changing && nowMs - _lastDraw < _changingGapMs) return Duration.zero;

    var progress = 1.0;
    if (changing) {
      final start = _changeStart ??= nowMs;
      progress = (nowMs - start) / DotRenderer.changeMs;
      if (progress >= 1) _oldView = null;
    }
    final old = _oldView;
    renderer.draw(
      source: view.source,
      color: view.color,
      seconds: still ? null : nowMs / 1000,
      nowMs: still ? 0 : nowMs,
      oldSource: old?.source,
      oldColor: old?.color ?? view.color,
      progress: progress,
    );
    _image.show(renderer.pixels, renderer.width, renderer.height);
    _lastDraw = nowMs;
    if (still) return null;
    return old != null ? Duration.zero : _steadyGap;
  }

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      image: widget.semanticLabel != null,
      label: widget.semanticLabel,
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            if (size.isEmpty) return const SizedBox.shrink();
            _update(
              CellGrid.fit(
                width: size.width,
                height: size.height,
                idealCell: widget.idealCell,
                devicePixelRatio: ratio,
              ),
            );
            return CustomPaint(
              size: size,
              painter: _DotPicturePainter(_image, _grid!.cellSize),
            );
          },
        ),
      ),
    );
  }
}

class _DotPicturePainter extends CustomPainter {
  _DotPicturePainter(this.image, this.cellSize) : super(repaint: image);

  final PixelImage image;
  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    image.paint(canvas, cellSize);
  }

  @override
  bool shouldRepaint(_DotPicturePainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.cellSize != cellSize;
}
