import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// The latest frame of a dot effect, as an image.
class PixelImage extends ChangeNotifier {
  ui.Image? _image;
  bool _busy = false;
  bool _disposed = false;

  /// The last frame is still being decoded, so skip this one.
  bool get isBusy => _busy;

  bool get isEmpty => _image == null;

  /// Copies [pixels], in rgba8888 order, into a new image.
  void show(Uint32List pixels, int width, int height) {
    assert(!_busy);
    _busy = true;
    ui.decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      width,
      height,
      ui.PixelFormat.rgba8888,
      (image) {
        _busy = false;
        if (_disposed) {
          image.dispose();
          return;
        }
        _image?.dispose();
        _image = image;
        notifyListeners();
      },
    );
  }

  /// Draws the image from the top left corner, [cellSize] per pixel.
  void paint(Canvas canvas, double cellSize) {
    final image = _image;
    if (image == null) return;
    final source =
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(
      image,
      source,
      Offset.zero & source.size * cellSize,
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _image?.dispose();
    _image = null;
    super.dispose();
  }
}

/// Fills its space with a [PixelImage] and follows its changes.
class PixelImagePainter extends CustomPainter {
  PixelImagePainter(this.image, this.cellSize) : super(repaint: image);

  final PixelImage image;
  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    image.paint(canvas, cellSize);
  }

  @override
  bool shouldRepaint(PixelImagePainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.cellSize != cellSize;
}
