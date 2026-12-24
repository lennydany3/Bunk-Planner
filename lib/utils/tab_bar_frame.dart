import 'dart:math' as math;

import 'dot_math.dart';

/// How long the block takes to move to another tab.
const tabChangeMs = 520.0;

/// The icon hops a moment after the change starts.
const tabHopDelayMs = 260.0;
const tabHopMs = 450.0;

const _square = 4;
const _iconColumns = 14;

/// A rectangle measured in cells.
typedef CellRect = ({int x, int y, int width, int height});

/// The squares under the open tab, plus the ones flying between tabs.
///
/// [progress] runs from 0 to 1 while moving from [from] to [to].
List<CellRect> tabBlockCells({
  required int columns,
  required int rows,
  required int tabs,
  required int from,
  required int to,
  required double progress,
  required double nowMs,
}) {
  final tabWidth = columns / tabs;
  bool inTab(double x, int tab) =>
      x >= tab * tabWidth && x < (tab + 1) * tabWidth - 1;

  final cells = <CellRect>[];
  final done = progress >= 1;
  final left = (to * tabWidth).ceil();
  final right = ((to + 1) * tabWidth).floor() - 1;

  if (done) {
    // At rest the block is one solid piece, trimmed to the tab.
    cells.add((
      x: left,
      y: _square,
      width: right - left,
      height: rows - _square,
    ));
    _addSparks(cells, left, (to + 1) * tabWidth - 2, nowMs / 1000);
    return cells;
  }

  final eased = progress * progress * (3 - 2 * progress);
  final swarm = (from + (to - from) * eased + 0.5) * tabWidth;
  final moving = from != to;
  final flicker = nowMs ~/ 60;
  for (var y = 0; y < rows; y += _square) {
    for (var x = 0; x < columns; x += _square) {
      final r = hash(x, y);
      final middle = x + _square / 2;
      final below = y >= _square;
      final builds = below && inTab(middle, to) && r < progress * 1.6 - 0.45;
      final breaks =
          moving && below && inTab(middle, from) && r > progress * 1.7;
      final flies =
          moving &&
          (middle - swarm).abs() < 26 &&
          hash(x + 9, y + flicker) > 0.62;
      if (builds || breaks || flies) {
        cells.add((x: x, y: y, width: _square, height: _square));
      }
    }
  }
  return cells;
}

void _addSparks(List<CellRect> cells, int from, double end, double seconds) {
  for (var x = from; x < end; x += 2) {
    final h =
        0.5 +
        0.5 *
            math.sin(x * 0.5 - seconds * 3) *
            math.cos(x * 0.21 + seconds * 1.7);
    if (h > 0.42) cells.add((x: x, y: 2, width: 1, height: 1));
    if (h > 0.74) cells.add((x: x + 1, y: 0, width: 1, height: 1));
  }
}

/// How many cells the new icon is lifted, [ms] after its hop starts.
int tabHopCells(double ms) {
  if (ms < 0 || ms >= tabHopMs) return 0;
  return (math.sin(ms / tabHopMs * math.pi) * 3).round();
}

/// The first column of a tab's icon.
int tabIconColumn(int tab, double tabWidth) =>
    ((tab + 0.5) * tabWidth - (_iconColumns + 1) / 2).round();

/// Rows of the icon, joined into runs so there is less to draw.
List<CellRect> iconRuns(List<String> icon) => [
  for (final (y, row) in icon.indexed)
    for (final run in RegExp('#+').allMatches(row))
      (x: run.start, y: y, width: run.end - run.start, height: 1),
];

const todayIcon = [
  '......##......', '..#...##...#..', '...#......#...', //
  '.....####.....', '....######....', '##.########.##', //
  '##.########.##', '....######....', '.....####.....', //
  '...#......#...', '..#...##...#..', '......##......', //
];
const daysOffIcon = [
  '.....####.....', '....#....#....', '....#....#....', //
  '##############', '##############', '###..####..###', //
  '###..####..###', '##############', '##############', //
  '###..####..###', '##############', '.##........##.', //
];
const subjectsIcon = [
  '##########....', '##########....', '..............', //
  '..##########..', '..##########..', '..............', //
  '....##########', '....##########', '..............', //
  '..##########..', '..##########..', '..............', //
];
const profileIcon = [
  '.....####.....', '....######....', '....######....', //
  '....######....', '.....####.....', '..............', //
  '...########...', '.############.', '##############', //
  '##############', '##############', '##############', //
];
