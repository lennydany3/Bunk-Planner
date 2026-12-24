import 'dart:math' as math;
import 'dart:typed_data';

import 'dot_math.dart';
import 'dot_sources.dart';

/// Turns grey pictures into dots, and breaks one picture into another.
class DotRenderer {
  DotRenderer(this.width, this.height, {this.eatenEdge = true})
    : pixels = Uint32List(width * height),
      _current = Uint8List(width * height),
      _previous = Uint8List(width * height);

  /// How long one picture takes to become another.
  static const changeMs = 760;
  static const _square = 10;

  final int width;
  final int height;

  /// Whether squares are missing along the bottom.
  final bool eatenEdge;

  /// The finished picture, in rgba8888 byte order.
  final Uint32List pixels;
  final Uint8List _current;
  final Uint8List _previous;

  /// Draws [source]. While changing, [progress] runs from 0 to 1 and
  /// [oldSource] is the picture being replaced. [nowMs] moves the eaten edge.
  void draw({
    required DotSource source,
    required int color,
    required double? seconds,
    required double nowMs,
    DotSource? oldSource,
    int oldColor = blackPixel,
    double progress = 1,
  }) {
    source.fill(_current, width, height, seconds);
    if (oldSource == null || progress >= 1) {
      _dither(_current, color, 0, 0, width, height);
    } else {
      oldSource.fill(_previous, width, height, seconds);
      _change(color, oldColor, progress);
    }
    if (eatenEdge) _eatEdge(nowMs);
  }

  void _dither(Uint8List grey, int color, int x0, int y0, int x1, int y1) {
    final limits = bayerThresholds;
    for (var y = y0; y < y1; y++) {
      final row = (y & 3) * 4;
      var i = y * width + x0;
      for (var x = x0; x < x1; x++, i++) {
        pixels[i] = grey[i] > limits[row + (x & 3)] ? color : blackPixel;
      }
    }
  }

  /// Each square goes: old picture, coarse squares, new picture.
  void _change(int color, int oldColor, double progress) {
    for (var by = 0; by * _square < height; by++) {
      final y0 = by * _square, y1 = math.min(height, y0 + _square);
      for (var bx = 0; bx * _square < width; bx++) {
        final x0 = bx * _square, x1 = math.min(width, x0 + _square);
        final wait = hash(bx, by) * 0.5 + (y0 / height) * 0.18;
        final q = (progress - wait * 0.75) / 0.48;
        if (q <= 0) {
          _dither(_previous, oldColor, x0, y0, x1, y1);
        } else if (q >= 1) {
          _dither(_current, color, x0, y0, x1, y1);
        } else {
          final size = q < 0.22 || q > 0.78 ? 5 : 10;
          final grey = q < 0.5 ? _previous : _current;
          _coarse(grey, q < 0.5 ? oldColor : color, size, x0, y0, x1, y1);
        }
      }
    }
  }

  void _coarse(
    Uint8List grey,
    int color,
    int size,
    int x0,
    int y0,
    int x1,
    int y1,
  ) {
    final half = size >> 1;
    for (var y = y0; y < y1; y += size) {
      final sampleY = math.min(height - 1, y + half);
      final bottom = math.min(y1, y + size);
      for (var x = x0; x < x1; x += size) {
        final sampleX = math.min(width - 1, x + half);
        final right = math.min(x1, x + size);
        final limit = 60 + hash(sampleX, sampleY + 7) * 120;
        final on = grey[sampleY * width + sampleX] > limit;
        for (var row = y; row < bottom; row++) {
          pixels.fillRange(
            row * width + x,
            row * width + right,
            on ? color : blackPixel,
          );
        }
      }
    }
  }

  void _eatEdge(double nowMs) {
    final tick = nowMs ~/ 420;
    for (var bx = 0; bx * _square < width; bx++) {
      final x0 = bx * _square, x1 = math.min(width, x0 + _square);
      final turn = (tick + (hash(bx, 5) * 9).toInt()) ~/ 9;
      for (var fromBottom = 1; fromBottom <= 2 * _square; fromBottom++) {
        final y = height - fromBottom;
        if (y < 0) break;
        final by = fromBottom ~/ _square;
        if (hash(bx, by * 31 + turn) < (by == 0 ? 0.62 : 0.2)) {
          pixels.fillRange(y * width + x0, y * width + x1, blackPixel);
        }
      }
    }
  }
}
