import 'dart:ui';

import '../utils/dot_math.dart';
import 'app_colors.dart';

/// The colour of an answer.
enum DotTone {
  /// Yellow: you can skip.
  skip(AppColors.yellow),

  /// Blue: go to class.
  go(AppColors.blue);

  const DotTone(this.color);

  final Color color;

  /// [color] in the byte order of a pixel buffer.
  int get pixel => argbToPixel(color.toARGB32());
}
