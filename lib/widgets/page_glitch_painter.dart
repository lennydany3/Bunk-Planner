import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../utils/dot_renderer.dart';

/// Paints the squares that a page has at this moment of the change. The page
/// that leaves has the squares in their first half, the new one the rest.
class GlitchPainter extends SnapshotPainter {
  GlitchPainter({
    required this.progress,
    required this.leaving,
    required this.color,
    required this.square,
    required this.down,
    required this.fromBottom,
  }) {
    progress.addListener(notifyListeners);
  }

  final Animation<double> progress;
  final bool leaving;

  /// Colour of the coarse squares.
  final Color color;

  /// Side of a square in logical pixels.
  final double square;

  /// Where this is along the picture: 0 is the top, 1 the bottom.
  final double down;
  final bool fromBottom;

  /// The page at one pixel per whole and per half square, for [_source].
  ui.Image? _whole, _halves, _source;

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => painter(context, offset);

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final columns = (size.width / square).ceil();
    final rows = (size.height / square).ceil();
    final top = fromBottom ? size.height - rows * square : 0.0;
    if (_source != image) {
      _disposeCoarse();
      _source = image;
      _whole = _shrink(image, size, top, columns, rows, 1);
      _halves = _shrink(image, size, top, columns * 2, rows * 2, 2);
    }

    final fine = _Sprites(), halves = _Sprites(), whole = _Sprites();
    for (var row = 0; row < rows; row++) {
      // Counted from the edge that both pages share.
      final by = fromBottom ? 200 + rows - row : (100 * down).toInt() + row;
      for (var column = 0; column < columns; column++) {
        final q = squareProgress(column, by, down, progress.value);
        if (leaving ? q >= 0.5 : q < 0.5) continue;
        final x = offset.dx + column * square;
        final y = offset.dy + top + row * square;
        if (q <= 0 || q >= 1) {
          // The first row may start above the page.
          final from = Rect.fromLTWH(
            column * square,
            top + row * square,
            square,
            square,
          ).intersect(Offset.zero & size);
          fine.add(
            offset.dx + from.left,
            offset.dy + from.top,
            1 / pixelRatio,
            from.left * pixelRatio,
            from.top * pixelRatio,
            from.width * pixelRatio,
            from.height * pixelRatio,
          );
        } else if (isHalfSquare(q)) {
          halves.add(x, y, square / 2, column * 2, row * 2, 2, 2);
        } else {
          whole.add(x, y, square, column, row, 1, 1);
        }
      }
    }

    final canvas = context.canvas;
    final paint = Paint()..isAntiAlias = false;
    fine.draw(canvas, image, paint);
    // One colour, either on or off like the dots, not faint.
    paint.colorFilter = ColorFilter.matrix([
      ...[0, 0, 0, 0, color.r * 255],
      ...[0, 0, 0, 0, color.g * 255],
      ...[0, 0, 0, 0, color.b * 255],
      ...[0, 0, 0, 50, -50 * 40],
    ]);
    halves.draw(canvas, _halves!, paint);
    whole.draw(canvas, _whole!, paint);
  }

  ui.Image _shrink(
    ui.Image image,
    Size size,
    double top,
    int width,
    int height,
    int perSquare,
  ) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(perSquare / square)
      ..translate(0, -top)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    final picture = recorder.endRecording();
    final small = picture.toImageSync(width, height);
    picture.dispose();
    return small;
  }

  void _disposeCoarse() {
    _whole?.dispose();
    _halves?.dispose();
    _whole = _halves = _source = null;
  }

  @override
  void dispose() {
    progress.removeListener(notifyListeners);
    _disposeCoarse();
    super.dispose();
  }

  @override
  bool shouldRepaint(GlitchPainter oldPainter) => oldPainter != this;
}

/// Pieces of one image, drawn in a single call.
class _Sprites {
  final _places = <double>[];
  final _pieces = <double>[];

  void add(
    double x,
    double y,
    double scale,
    num left,
    num top,
    num width,
    num height,
  ) {
    _places.addAll([scale, 0, x, y]);
    _pieces.addAll([
      left.toDouble(),
      top.toDouble(),
      (left + width).toDouble(),
      (top + height).toDouble(),
    ]);
  }

  void draw(Canvas canvas, ui.Image image, Paint paint) {
    if (_places.isEmpty) return;
    canvas.drawRawAtlas(
      image,
      Float32List.fromList(_places),
      Float32List.fromList(_pieces),
      null,
      null,
      null,
      paint,
    );
  }
}
