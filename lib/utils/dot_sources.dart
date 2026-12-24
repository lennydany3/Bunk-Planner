import 'dart:math' as math;
import 'dart:typed_data';

import 'dot_math.dart';

/// Fills a grid of cells with grey values from 0 to 255.
abstract class DotSource {
  /// [seconds] since the picture appeared, or null for a still picture.
  void fill(Uint8List out, int width, int height, double? seconds);
}

/// Every frame of one clip, one byte per cell.
class ClipFrames {
  const ClipFrames(this.bytes, this.count);

  static const width = 260;
  static const height = 214;

  final Uint8List bytes;
  final int count;

  /// Cuts a sheet, 8 frames per row, into frames. [rgba] has 4 bytes a pixel.
  static Uint8List cut(Uint8List rgba, int sheetWidth, int count) {
    const perRow = 8;
    final out = Uint8List(count * width * height);
    var o = 0;
    for (var frame = 0; frame < count; frame++) {
      final left = (frame % perRow) * width;
      final top = (frame ~/ perRow) * height;
      for (var y = 0; y < height; y++) {
        var i = ((top + y) * sheetWidth + left) * 4;
        for (var x = 0; x < width; x++, i += 4) {
          out[o++] = rgba[i];
        }
      }
    }
    return out;
  }
}

class ClipSource implements DotSource {
  ClipSource(this.frames);

  static const framesPerSecond = 12;
  static const _stillFrame = 5;

  final ClipFrames frames;
  Int32List _columns = Int32List(0);
  int _forHeight = -1;

  @override
  void fill(Uint8List out, int width, int height, double? seconds) {
    const fw = ClipFrames.width, fh = ClipFrames.height;
    final frame = seconds == null
        ? _stillFrame
        : (seconds * framesPerSecond).floor() % frames.count;
    final start = frame * fw * fh;

    // Cover the area. A taller one zooms in, a shorter one crops both ends.
    final across = width / fw, down = height / fh;
    final tall = down > across * 1.05;
    final zoom = tall ? down : across;
    final shiftX = tall ? 24 : 0;
    final cropped = fh - height / zoom;
    final shiftY = cropped > fh * 0.05 ? cropped / 2 : 0.0;

    if (_columns.length != width || _forHeight != height) {
      _forHeight = height;
      _columns = Int32List(width);
      for (var x = 0; x < width; x++) {
        _columns[x] = math.min(fw - 1, (x / zoom + shiftX).toInt());
      }
    }
    final bytes = frames.bytes;
    final columns = _columns;
    var i = 0;
    for (var y = 0; y < height; y++) {
      final row = start + math.min(fh - 1, (y / zoom + shiftY).toInt()) * fw;
      for (var x = 0; x < width; x++) {
        out[i++] = bytes[row + columns[x]];
      }
    }
  }
}

/// Text with a slow wave of light. [mask] is the text drawn at the same size,
/// one byte per cell. An empty mask gives only the wave.
class TextSource implements DotSource {
  TextSource(this.mask);

  final Uint8List mask;

  @override
  void fill(Uint8List out, int width, int height, double? seconds) {
    final t = seconds ?? 1;
    final sines = Float64List(width), cosines = Float64List(width);
    final fade = Float64List(width);
    for (var x = 0; x < width; x++) {
      sines[x] = math.sin(x * 0.045);
      cosines[x] = math.cos(x * 0.045);
      fade[x] = 1 - x / width * 0.3;
    }
    final hasText = mask.length == out.length;
    var i = 0;
    for (var y = 0; y < height; y++) {
      final phase = t * 0.9 + math.sin(y * 0.06 + t * 0.5) * 1.6;
      final swing = math.cos(y * 0.05 - t * 0.7);
      final a = math.cos(phase) * swing, b = math.sin(phase) * swing;
      for (var x = 0; x < width; x++, i++) {
        // sin(x * 0.045 + phase) * swing, without a sine for every cell.
        final wave = sines[x] * a + cosines[x] * b;
        if (hasText && mask[i] > 128) {
          out[i] = (178 + wave * 76).toInt();
        } else {
          final light = wave * 60 - 22;
          out[i] = light > 0 ? (light * fade[x]).toInt() : 0;
        }
      }
    }
  }
}

/// Solid square: went. Hollow: missed. Small dot: to come. Blinking: next.
class SemesterSource implements DotSource {
  SemesterSource({
    required int attended,
    required int held,
    required this.total,
    List<bool> recorded = const [],
  }) : held = held + recorded.length,
       _missed = {
         ...scatterMissed(attended: attended, held: held),
         for (final (i, went) in recorded.indexed)
           if (!went) held + i,
       };

  static const columns = 20;

  final int held;
  final int total;
  final Set<int> _missed;

  /// Spreads missed hours over the held ones, always in the same places.
  static Set<int> scatterMissed({required int attended, required int held}) {
    final order = [
      for (var i = 0; i < held; i++) (i, hash(i, 77) + hash(i >> 2, 5) * 0.8),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return {for (final (i, _) in order.take(held - attended)) i};
  }

  @override
  void fill(Uint8List out, int width, int height, double? seconds) {
    final t = seconds ?? 1;
    out.fillRange(0, out.length, 0);
    final rows = (total + columns - 1) ~/ columns;
    if (rows == 0) return;
    final size = math.max(5, math.min(width ~/ columns, (height - 3) ~/ rows));
    final left = math.max(0, (width - size * columns) ~/ 2);
    final middle = size ~/ 2;

    for (var i = 0; i < total; i++) {
      final c = i % columns, r = i ~/ columns;
      final x0 = left + c * size, y0 = r * size + 3;
      final went = i < held && !_missed.contains(i);
      final missed = i < held && !went;
      final blink = i == held && math.sin(t * 5) > 0;
      final wave = 0.5 + 0.5 * math.sin(c * 0.42 + r * 0.55 - t * 2.1);
      final shade = wave * wave * 150 / (2 * size);

      for (var y = 1; y < size - 1; y++) {
        if (y0 + y >= height) break;
        final row = (y0 + y) * width + x0;
        for (var x = 1; x < size - 1; x++) {
          if (x0 + x >= width) break;
          int light;
          if (blink) {
            light = 255;
          } else if (went) {
            light = (255 - shade * (x + y)).toInt();
          } else if (missed) {
            final edge = x == 1 || y == 1 || x == size - 2 || y == size - 2;
            light = edge ? 255 : 0;
          } else {
            final dot = (x - middle).abs() <= 1 && (y - middle).abs() <= 1;
            light = dot ? 255 : 0;
          }
          out[row + x] = light;
        }
      }
    }
  }
}

/// A plain, scannable code. Dots travel outwards from it in square waves.
class QrSource implements DotSource {
  QrSource(this.rows);

  static const _quietZone = 4;
  static const _dark = -1.0;
  static const _light = 0.0;

  /// Past this many cells from the plate it is always black.
  static const _reach = 42;

  final List<String> rows;

  /// For each cell: dark or light module, or its distance to the plate.
  Float64List _map = Float64List(0);
  int _mapWidth = 0;

  @override
  void fill(Uint8List out, int width, int height, double? seconds) {
    if (_map.length != out.length || _mapWidth != width) {
      _measure(width, height);
    }
    final t = seconds ?? 1;
    final flicker = (t * 3).toInt() * 7;
    // Beside the plate distances are whole numbers, so work them out once.
    final straight = Float64List(_reach);
    for (var d = 1; d < _reach; d++) {
      straight[d] = _glow(d.toDouble(), t);
    }
    final sparkles = List.filled((width >> 2) + 1, false);

    var i = 0;
    for (var y = 0; y < height; y++) {
      if (y & 3 == 0) {
        for (var bx = 0; bx < sparkles.length; bx++) {
          sparkles[bx] = hash(bx, (y >> 2) + flicker) > 0.93;
        }
      }
      for (var x = 0; x < width; x++, i++) {
        final d = _map[i];
        if (d <= 0) {
          out[i] = d == _dark ? 0 : 255;
          continue;
        }
        if (d >= _reach) {
          out[i] = 0;
          continue;
        }
        final whole = d.toInt();
        var light = d == whole ? straight[whole] : _glow(d, t);
        if (sparkles[x >> 2]) light -= 0.35;
        out[i] = light <= 0 ? 0 : (math.min(1.0, light) * 255).toInt();
      }
    }
  }

  static double _glow(double d, double t) {
    final wave = 0.5 + 0.5 * math.sin(d * 0.3 - t * 3.2);
    return math.max(0, 1.04 - d / 40) * (0.3 + 0.7 * wave * wave);
  }

  void _measure(int width, int height) {
    _map = Float64List(width * height);
    _mapWidth = width;
    final modules = rows.length;
    // The plate takes about four fifths of the width, whatever the code size.
    final room = math.min(width, height) * 0.8;
    final size = math.max(1, room ~/ (modules + 2 * _quietZone));
    final code = modules * size, quiet = _quietZone * size;
    final x0 = (width - code) >> 1, y0 = (height - code) >> 1;

    int outside(int v, int start) => math.max(
      0,
      math.max(start - quiet - v, v - (start + code + quiet - 1)),
    );
    bool isDark(int x, int y) {
      if (x < x0 || y < y0 || x >= x0 + code || y >= y0 + code) return false;
      return rows[(y - y0) ~/ size][(x - x0) ~/ size] == '1';
    }

    var i = 0;
    for (var y = 0; y < height; y++) {
      final ay = outside(y, y0);
      for (var x = 0; x < width; x++, i++) {
        final ax = outside(x, x0);
        if (ax == 0 && ay == 0) {
          _map[i] = isDark(x, y) ? _dark : _light;
        } else if (ax == 0 || ay == 0) {
          _map[i] = (ax + ay).toDouble();
        } else {
          _map[i] = math.max(ax, ay) * 0.7 + math.sqrt(ax * ax + ay * ay) * 0.3;
        }
      }
    }
  }
}
