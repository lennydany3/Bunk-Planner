/// The logo that comes to life when the app opens. Pure functions.
library;

import 'dot_math.dart';

/// The logo in squares, as in `splash_logo.xml`.
const splashLogo = [
  '######...',
  '#######.#',
  '##...#...',
  '##...##..',
  '######...',
  '######...',
  '##...##..',
  '##...##..',
  '#######..',
  '######...',
];

const splashColumns = 9;
const splashRows = 10;

/// Side of a square of the logo, in logical pixels. Android draws it at the
/// same size while the app starts.
const splashCell = 12.0;

const splashMs = 1400;

/// The logo stands still at first, so nobody sees Android hand over.
const _startMs = 150;
const _sweepMs = 450;
const _flashMs = 240;
const _breakMs = 850;
const _tickMs = 70;

enum SplashColor { none, yellow, blue, white }

/// A square of the logo after [ms]. The colours run from the top left to the
/// bottom right.
SplashColor logoColor(int column, int row, double ms) {
  if (splashLogo[row][column] != '#') return SplashColor.none;
  final way = (column + row) / (splashColumns + splashRows - 2);
  final flash = (ms - _startMs - way * _sweepMs) / _flashMs;
  if (flash < 0 || flash >= 1) return SplashColor.yellow;
  return flash < 0.6 ? SplashColor.blue : SplashColor.white;
}

/// How many columns to the right of the logo loose squares reach.
const splashLoose = 6;

/// Whether a loose square shows, [away] columns from the right of the logo.
bool isLoose(int away, int row, double ms) {
  if (ms < _startMs || row >= splashRows) return false;
  final tick = (ms - _startMs) ~/ _tickMs;
  // They move one column each tick, and get fewer on the way.
  return hash(away - tick, row * 31) < 0.3 * (1 - away / splashLoose);
}

/// What a coarse square of the black page does after [ms]. [down] goes from 0
/// at the top to 1 at the bottom.
enum SplashSquare { closed, flashing, open }

SplashSquare pageSquare(int bx, int by, double down, double ms) {
  final progress = (ms - _breakMs) / (splashMs - _breakMs);
  final late = progress - hash(bx, by) * 0.55 - down * 0.25;
  if (late <= 0) return SplashSquare.closed;
  return late < 0.18 ? SplashSquare.flashing : SplashSquare.open;
}
