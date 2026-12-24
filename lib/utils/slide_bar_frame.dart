import 'dart:math' as math;
import 'dart:typed_data';

import 'dot_math.dart';

/// Letting go past this point completes the slide.
const slideDonePoint = 0.82;

/// How long the bar takes to fill, and when its action runs.
const slideFillMs = 420.0;
const slideFinishMs = 460.0;

const _hopSeconds = 0.9;

/// How far the handle hops, in logical pixels, after a tap.
double slideHop(double secondsSinceTap) {
  if (secondsSinceTap < 0 || secondsSinceTap >= _hopSeconds) return 0;
  return math.sin(secondsSinceTap * 7).abs() *
      20 *
      (1 - secondsSinceTap / _hopSeconds);
}

/// How visible the label is with the handle at [position].
double slideLabelOpacity(double position) => math.max(0, 1 - position * 2.6);

/// Draws the dots of the slide bar into [pixels].
///
/// [position] is the handle from 0 to 1, [handleColumn] its middle in cells,
/// and [fill] how full the bar is once the slide is done.
void drawSlideDots(
  Uint32List pixels, {
  required int width,
  required int height,
  required int color,
  required double seconds,
  required double position,
  required double handleColumn,
  double fill = 0,
}) {
  final limits = bayerFractions;
  final sparkRow = (seconds * 9).toInt() * 17;
  final sparkLimit = 0.9 - position * 0.12;
  final glowReach = 5 + position * 12;

  // These parts depend on the column only.
  final trail = Float64List(width), glow = Float64List(width);
  for (var x = 0; x < width; x++) {
    final d = handleColumn - x;
    if (d > 0) {
      trail[x] = math.min(1, 0.42 + 0.7 * math.exp(-d / 26) + position * 0.5);
    } else {
      final sweep = math.max(0.0, math.sin(x * 0.055 - seconds * 2.6));
      final hint = math.pow(sweep, 6) * 0.24 * (1 - position);
      glow[x] = math.max(math.exp(d / glowReach) * 0.75, hint);
    }
  }

  var i = 0;
  for (var y = 0; y < height; y++) {
    final bend = math.sin(y * 0.4 + seconds * 2) - seconds * 5;
    for (var x = 0; x < width; x++, i++) {
      final d = handleColumn - x;
      double light;
      if (d > 0) {
        final wave = math.sin(x * 0.16 + bend) * 0.5 + 0.5;
        light = trail[x] - wave * 0.3 * (1 - position);
      } else {
        light = glow[x];
        if (d > -34 && hash(x >> 1, (y >> 1) + sparkRow) > sparkLimit) {
          light += 0.34 * (1 + d / 34);
        }
      }
      var on = light > limits[bayerIndex(x, y)];
      if (!on && fill > 0) on = hash(x ~/ 7, y ~/ 7 + 40) < fill * 1.25;
      pixels[i] = on ? color : blackPixel;
    }
  }
}

/// One of the two arrows on the handle.
const slideArrow = [
  '..#....',
  '..##...',
  '..###..',
  '..####.',
  '..###..',
  '..##...',
  '..#....',
];
