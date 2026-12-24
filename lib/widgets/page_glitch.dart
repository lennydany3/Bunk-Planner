import 'package:flutter/widgets.dart';

import '../theme/dot_tone.dart';
import '../utils/dot_math.dart';
import '../utils/dot_renderer.dart';
import 'page_glitch_painter.dart';

/// Breaks the text and controls of one page into those of the next, in the
/// same squares and at the same time as the dot picture changes.
///
/// Both pages are on screen during the change. `PageFrame` wraps its parts in
/// [GlitchLayer]s.
class PageGlitch extends InheritedWidget {
  const PageGlitch({
    super.key,
    required this.progress,
    required this.changing,
    this.leaving = false,
    this.betweenRoutes = false,
    required super.child,
  });

  /// Runs from 0 to 1 over [duration], at an even speed like the picture.
  final Animation<double> progress;

  static const duration = Duration(milliseconds: DotRenderer.changeMs);

  final bool changing;

  /// The page on its way out.
  final bool leaving;

  /// Each page is a route of its own. The one that leaves keeps its picture,
  /// which breaks up too. Otherwise the next page has taken it over.
  final bool betweenRoutes;

  static PageGlitch? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageGlitch>();

  @override
  bool updateShouldNotify(PageGlitch oldWidget) =>
      oldWidget.progress != progress ||
      oldWidget.changing != changing ||
      oldWidget.leaving != leaving ||
      oldWidget.betweenRoutes != betweenRoutes;
}

/// One part of a page. Shows [child] as it is while no page is changing.
class GlitchLayer extends StatefulWidget {
  const GlitchLayer({
    super.key,
    required this.tone,
    this.isAbovePicture = false,
    this.isPinnedToBottom = false,
    required this.child,
  });

  /// Colour of the coarse squares.
  final DotTone tone;

  /// The change runs down the picture, so parts above it start earlier.
  final bool isAbovePicture;

  /// Lines the squares up with the bottom, where both pages agree.
  final bool isPinnedToBottom;
  final Widget child;

  @override
  State<GlitchLayer> createState() => _GlitchLayerState();
}

class _GlitchLayerState extends State<GlitchLayer> {
  /// Squares of the new page show up after this, so its slide bar has time to
  /// draw its first dots.
  static const _retakeAt = 0.2;

  final _snapshot = SnapshotController();
  GlitchPainter? _painter;
  Animation<double>? _progress;
  bool _retaken = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(GlitchLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tone != widget.tone) _update();
  }

  void _update() {
    final page = PageGlitch.of(context);
    if (page == null) return;
    if (_progress != page.progress) {
      _progress?.removeListener(_retake);
      _progress = page.progress..addListener(_retake);
    }
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final cell = CellGrid.fit(
      width: width,
      height: width,
      idealCell: 1.5,
      devicePixelRatio: ratio,
    ).cellSize;
    _painter?.dispose();
    _painter = GlitchPainter(
      progress: page.progress,
      leaving: page.leaving,
      color: widget.tone.color,
      square: cell * DotRenderer.square,
      down: widget.isAbovePicture ? 0 : 1,
      fromBottom: widget.isPinnedToBottom,
    );
    _retaken = page.leaving;
    _snapshot
      ..allowSnapshotting = page.changing
      ..clear();
  }

  void _retake() {
    if (_retaken || _progress!.value < _retakeAt) return;
    _retaken = true;
    _snapshot.clear();
  }

  @override
  void dispose() {
    _progress?.removeListener(_retake);
    _painter?.dispose();
    _snapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painter = _painter;
    if (painter == null) return widget.child;
    return SnapshotWidget(
      controller: _snapshot,
      painter: painter,
      mode: SnapshotMode.permissive,
      child: widget.child,
    );
  }
}
