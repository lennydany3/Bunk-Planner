import 'dart:math' as math;
import 'dart:typed_data';

import 'dot_math.dart';
import 'dot_sources.dart';

/// A photo of a timetable in which only the writing and the lines glow.
class PhotoPicture {
  const PhotoPicture(this.glow, this.width, this.height);

  /// Wide enough for the dots of any phone.
  static const _widest = 520;

  /// One byte per pixel, 255 for writing.
  final Uint8List glow;
  final int width;
  final int height;

  /// [rgba] has 4 bytes a pixel. Compares every place with what is around it,
  /// so shadows and grey paper stay black. Works for light writing on a dark
  /// page as well.
  factory PhotoPicture.of(Uint8List rgba, int fromWidth, int fromHeight) {
    final step = math.max(
      1,
      (math.max(fromWidth, fromHeight) / _widest).ceil(),
    );
    final width = math.max(1, fromWidth ~/ step);
    final height = math.max(1, fromHeight ~/ step);
    final light = Float64List(width * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var sum = 0;
        for (var sy = 0; sy < step; sy++) {
          var i = ((y * step + sy) * fromWidth + x * step) * 4;
          for (var sx = 0; sx < step; sx++, i += 4) {
            sum += rgba[i] * 3 + rgba[i + 1] * 6 + rgba[i + 2];
          }
        }
        light[y * width + x] = sum / (10 * step * step);
      }
    }

    final around = _blur(light, width, height, math.max(4, width ~/ 24));
    var total = 0.0;
    for (final l in light) {
      total += l;
    }
    final sign = total / light.length < 110 ? -1 : 1;
    final difference = Float64List(light.length);
    for (var i = 0; i < light.length; i++) {
      difference[i] = math.max(0, (around[i] - light[i]) * sign);
    }
    // The strongest writing is white, and the noise of the paper black.
    final sorted = Float64List.fromList(difference)..sort();
    final top = math.max(24, sorted[(sorted.length * 0.97).toInt()]);
    final glow = Uint8List(light.length);
    for (var i = 0; i < glow.length; i++) {
      glow[i] = ((difference[i] / top - 0.18) / 0.62 * 255)
          .clamp(0, 255)
          .toInt();
    }
    return PhotoPicture(glow, width, height);
  }

  /// The average of a square around each place.
  static Float64List _blur(Float64List from, int width, int height, int r) {
    // Sums of everything above and to the left.
    final sums = Float64List((width + 1) * (height + 1));
    for (var y = 0; y < height; y++) {
      var row = 0.0;
      for (var x = 0; x < width; x++) {
        row += from[y * width + x];
        sums[(y + 1) * (width + 1) + x + 1] =
            sums[y * (width + 1) + x + 1] + row;
      }
    }
    final result = Float64List(from.length);
    for (var y = 0; y < height; y++) {
      final top = math.max(0, y - r) * (width + 1);
      final bottom = math.min(height, y + r + 1) * (width + 1);
      final rows = (bottom - top) ~/ (width + 1);
      for (var x = 0; x < width; x++) {
        final left = math.max(0, x - r), right = math.min(width, x + r + 1);
        final sum =
            sums[bottom + right] -
            sums[bottom + left] -
            sums[top + right] +
            sums[top + left];
        result[y * width + x] = sum / (rows * (right - left));
      }
    }
    return result;
  }
}

/// A bright band moves down the photo, and squares with writing turn solid
/// behind it. Only decoration: it does not show what was found.
class PhotoSource implements DotSource {
  PhotoSource(this.picture);

  static const _square = 10;
  static const _stillAt = 0.62;

  final PhotoPicture picture;
  Uint8List _glow = Uint8List(0);
  Uint8List _hasWriting = Uint8List(0);
  int _forWidth = 0;
  int _top = 0;
  int _bottom = 0;

  /// Fits the whole photo into the picture.
  void _fit(int width, int height) {
    _forWidth = width;
    _glow = Uint8List(width * height);
    final zoom = math.min(width / picture.width, height / picture.height);
    final w = math.max(1, (picture.width * zoom).floor());
    final h = math.max(1, (picture.height * zoom).floor());
    final left = (width - w) ~/ 2;
    _top = (height - h) ~/ 2;
    _bottom = _top + h;
    for (var y = 0; y < h; y++) {
      final y0 = (y / zoom).floor();
      final y1 = math.min(
        picture.height,
        math.max(y0 + 1, ((y + 1) / zoom).floor()),
      );
      for (var x = 0; x < w; x++) {
        final x0 = (x / zoom).floor();
        final x1 = math.min(
          picture.width,
          math.max(x0 + 1, ((x + 1) / zoom).floor()),
        );
        var sum = 0, most = 0;
        for (var py = y0; py < y1; py++) {
          for (var px = x0; px < x1; px++) {
            final v = picture.glow[py * picture.width + px];
            sum += v;
            if (v > most) most = v;
          }
        }
        // Thin lines would fade in a plain average.
        final average = sum / ((y1 - y0) * (x1 - x0));
        _glow[(_top + y) * width + left + x] = (average + most) ~/ 2;
      }
    }
    final across = (width + _square - 1) ~/ _square;
    final down = (height + _square - 1) ~/ _square;
    final lit = Uint16List(across * down);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (_glow[y * width + x] > 115) {
          lit[y ~/ _square * across + x ~/ _square]++;
        }
      }
    }
    _hasWriting = Uint8List.fromList([
      for (final (i, n) in lit.indexed) n > 14 && hash(i, 3) < 0.7 ? 1 : 0,
    ]);
  }

  @override
  void fill(Uint8List out, int width, int height, double? seconds) {
    if (_glow.length != out.length || _forWidth != width) _fit(width, height);
    final t = seconds ?? 1;
    final part = seconds == null ? _stillAt : (seconds * 0.16) % 1.15;
    final band = _top + part * (_bottom - _top);
    final across = (width + _square - 1) ~/ _square;
    var i = 0;
    for (var y = 0; y < height; y++) {
      final behind = band - y;
      final tail = behind > 0 && behind < 22 ? (1 - behind / 22) * 0.55 : 0.0;
      final row = y ~/ _square * across;
      final isInside = y >= _top && y < _bottom;
      for (var x = 0; x < width; x++, i++) {
        if (isInside && behind.abs() < 2) {
          out[i] = 255;
          continue;
        }
        var light = _glow[i] / 255 * 0.92;
        if (behind > 0 &&
            _hasWriting[row + x ~/ _square] == 1 &&
            hash(x ~/ 5, y ~/ 5) < behind / 26 * 1.2) {
          light = light > 0.45 ? 0 : 0.86 + 0.14 * math.sin(x * 0.1 - t * 3);
        }
        if (isInside && tail > light) light = tail;
        out[i] = (light * 255).clamp(0, 255).toInt();
      }
    }
  }
}
