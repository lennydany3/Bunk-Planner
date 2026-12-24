/// The dots of the timetable grid. Ported from `timetable_reference.html`.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'dot_math.dart';

enum BlockLook {
  /// Filled, with moving dots in the lower part.
  solid,

  /// Only a border.
  outline,
}

/// One class in the grid, measured in dots.
class GridBlock {
  const GridBlock({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.look,
    required this.color,
    this.filled = 1,
  });

  final int left;
  final int top;

  /// The first column and row outside of it.
  final int right;
  final int bottom;
  final BlockLook look;

  /// In rgba8888 byte order.
  final int color;

  /// From 0 to 1 while it turns from squares into a solid block.
  final double filled;
}

/// Draws all [blocks] on black.
void drawWeekGrid(
  Uint32List pixels, {
  required int width,
  required int height,
  required List<GridBlock> blocks,
  required double seconds,
}) {
  pixels.fillRange(0, width * height, blackPixel);
  for (final b in blocks) {
    final right = math.min(b.right, width), bottom = math.min(b.bottom, height);
    final rows = math.max(1, b.bottom - b.top - 1);
    for (var y = b.top; y < bottom; y++) {
      final down = (y - b.top) / rows;
      final edgeRow = y == b.top || y == b.bottom - 1;
      for (var x = b.left; x < right; x++) {
        final edge = edgeRow || x == b.left || x == b.right - 1;
        if (!(b.look == BlockLook.solid
            ? _isSolidDot(b, x, y, down, seconds)
            : edge)) {
          continue;
        }
        pixels[y * width + x] = b.color;
      }
    }
  }
}

bool _isSolidDot(GridBlock b, int x, int y, double down, double seconds) {
  if (b.filled < 1 && !_isSquareIn(b, x, y)) return false;
  if (down <= 0.55) return true;
  final wave = 0.5 + 0.5 * math.sin(x * 0.09 + y * 0.13 - seconds * 2.1);
  final light = 1 - wave * wave * 0.75 * (down - 0.55) / 0.45;
  return light > bayerFractions[bayerIndex(x, y)];
}

/// While a block is filled, its 10-dot squares come in one by one, each first
/// as small squares.
bool _isSquareIn(GridBlock b, int x, int y) {
  final column = (x - b.left) ~/ 10, row = (y - b.top) ~/ 10;
  final q = (b.filled - hash(b.left + column, b.top + row) * 0.6) / 0.4;
  if (q <= 0) return false;
  return q >= 0.5 || hash((x - b.left) ~/ 5, (y - b.top) ~/ 5 + 7) < 0.5;
}
