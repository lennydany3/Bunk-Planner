import 'dart:ui';

/// Every colour in the app. Yellow means "you can skip", blue means "go".
abstract final class AppColors {
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const yellow = Color(0xFFF4C430);
  static const blue = Color(0xFF3D7BFF);

  /// Second headline line, rows not in focus, thin button borders.
  static const greyHeadline = Color(0xFF8F8F8F);

  /// Small labels, idle tab icons and labels.
  static const greyText = Color(0xFFA0A0A0);

  /// "Skip intro" and the days off cost line. From the reference markup.
  static const greyNote = Color(0xFFB0B0B0);

  /// Tile labels and the legend.
  static const greySoft = Color(0xFFC0C0C0);

  /// Classes in the grid that are not chosen.
  static const gridBorder = Color(0xFF6E6E6E);

  static const line = Color(0xFF333333);
  static const tileBorder = Color(0xFF555555);
  static const progressOff = Color(0xFF444444);
}
