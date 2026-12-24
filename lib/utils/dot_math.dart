/// The small maths shared by every dot effect. Ported from `dots.js`.
library;

const _mask = 0xFFFFFFFF;

/// 32 bit multiply, like `Math.imul`. Split in two so it is also exact in a
/// browser, where whole numbers lose precision above 53 bits.
int imul(int a, int b) {
  final x = a & _mask;
  final y = b & _mask;
  final low = (x & 0xFFFF) * y;
  final high = (((x >> 16) * y) & 0xFFFF) * 0x10000;
  return (low + high) & _mask;
}

/// A repeatable random number from 0 up to 1 for a pair of whole numbers.
double hash(int x, int y) {
  var n = (imul(x, 374761393) + imul(y, 668265263)) & _mask;
  n = imul(n ^ (n >> 13), 1274126177);
  return (n ^ (n >> 16)) / 4294967296;
}

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// Brightness a dot must pass, from 0 to 255. Index with [bayerIndex].
final List<int> bayerThresholds = [for (final v in _bayer) v * 16 + 8];

/// The same table for values from 0 to 1.
final List<double> bayerFractions = [for (final v in _bayer) (v + 0.5) / 16];

int bayerIndex(int x, int y) => (y & 3) * 4 + (x & 3);

/// Turns an ARGB colour into the byte order of an rgba8888 pixel buffer.
int argbToPixel(int argb) =>
    (argb & 0xFF00FF00) | ((argb & 0xFF) << 16) | ((argb >> 16) & 0xFF);

const int blackPixel = 0xFF000000;

/// Square cells that always cover a whole number of screen pixels, so dots
/// stay even on every phone.
class CellGrid {
  const CellGrid._(this.columns, this.rows, this.cellSize);

  /// [idealCell] is the cell size in the design, in logical pixels.
  factory CellGrid.fit({
    required double width,
    required double height,
    required double idealCell,
    required double devicePixelRatio,
  }) {
    final pixels = (idealCell * devicePixelRatio).round();
    final cell = (pixels < 1 ? 1 : pixels) / devicePixelRatio;
    // The small allowance stops rounding noise from adding a cell.
    int count(double length) {
      final n = (length / cell - 0.001).ceil();
      return n < 1 ? 1 : n;
    }

    return CellGrid._(count(width), count(height), cell);
  }

  final int columns;
  final int rows;

  /// Logical pixels per cell.
  final double cellSize;

  @override
  bool operator ==(Object other) =>
      other is CellGrid &&
      other.columns == columns &&
      other.rows == rows &&
      other.cellSize == cellSize;

  @override
  int get hashCode => Object.hash(columns, rows, cellSize);
}
