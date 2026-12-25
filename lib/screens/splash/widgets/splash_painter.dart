import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/splash_frame.dart';

/// Draws the logo on black, and then breaks the black up so that the page
/// behind it shows.
class SplashPainter extends CustomPainter {
  SplashPainter(this.progress) : super(repaint: progress);

  /// From 0 to 1 over [splashMs].
  final Animation<double> progress;

  static const _square = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final ms = progress.value * splashMs;
    final paint = Paint()..isAntiAlias = false;

    final black = Path(), flashes = Path();
    final rows = (size.height / _square).ceil();
    for (var by = 0; by < rows; by++) {
      for (var bx = 0; bx * _square < size.width; bx++) {
        final square = Rect.fromLTWH(
          bx * _square,
          by * _square,
          _square,
          _square,
        );
        final state = pageSquare(bx, by, by / rows, ms);
        if (state != SplashSquare.open) black.addRect(square);
        if (state == SplashSquare.flashing) {
          flashes.addRect(square.deflate(_square / 3));
        }
      }
    }
    canvas
      ..drawPath(black, paint..color = AppColors.black)
      ..drawPath(flashes, paint..color = AppColors.yellow);

    final corner =
        size.center(Offset.zero) -
        const Offset(splashColumns / 2, splashRows / 2) * splashCell;
    void draw(int column, int row, Color color) {
      final cell =
          corner + Offset(column * splashCell, row * splashCell) &
          const Size.square(splashCell);
      final bx = cell.center.dx ~/ _square, by = cell.center.dy ~/ _square;
      if (pageSquare(bx, by, by / rows, ms) != SplashSquare.closed) return;
      canvas.drawRect(cell, paint..color = color);
    }

    for (var row = 0; row < splashRows; row++) {
      for (var column = 0; column < splashColumns; column++) {
        switch (logoColor(column, row, ms)) {
          case SplashColor.none:
            break;
          case SplashColor.yellow:
            draw(column, row, AppColors.yellow);
          case SplashColor.blue:
            draw(column, row, AppColors.blue);
          case SplashColor.white:
            draw(column, row, AppColors.white);
        }
      }
      for (var away = 0; away < splashLoose; away++) {
        if (isLoose(away, row, ms)) {
          draw(splashColumns + away, row, AppColors.yellow);
        }
      }
    }
  }

  @override
  bool shouldRepaint(SplashPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
