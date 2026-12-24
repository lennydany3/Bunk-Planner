import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/slide_bar_frame.dart';
import 'pixel_image.dart';

/// Where the handle of a slide bar is.
@immutable
class SlideHandle {
  const SlideHandle({required this.position, required this.left});

  /// From 0 to 1.
  final double position;

  /// Left edge in logical pixels, with the hop added.
  final double left;

  @override
  bool operator ==(Object other) =>
      other is SlideHandle && other.position == position && other.left == left;

  @override
  int get hashCode => Object.hash(position, left);
}

/// Dots at the back, then the label, the border and the handle.
class SlideBarPainter extends CustomPainter {
  SlideBarPainter({
    required this.dots,
    required this.handle,
    required this.cellSize,
    required this.devicePixelRatio,
    required this.label,
    required this.textScaler,
  }) : super(repaint: Listenable.merge([dots, handle]));

  final PixelImage dots;
  final ValueListenable<SlideHandle> handle;
  final double cellSize;
  final double devicePixelRatio;
  final String label;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    dots.paint(canvas, cellSize);
    _paintLabel(canvas, size);
    canvas.drawRect(
      (Offset.zero & size).deflate(0.5),
      Paint()
        ..color = AppColors.greyHeadline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    _paintHandle(canvas, size.height);
  }

  void _paintLabel(Canvas canvas, Size size) {
    final opacity = slideLabelOpacity(handle.value.position);
    if (opacity <= 0) return;
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: AppTextStyles.button.copyWith(
          color: AppColors.white.withValues(alpha: opacity),
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();

    final room = size.width - size.height - 28;
    final scale = math.min(1.0, room / text.width);
    final width = text.width * scale, height = text.height * scale;
    final middle = Offset((size.width + size.height) / 2, size.height / 2);
    canvas.drawRect(
      Rect.fromCenter(
        center: middle,
        width: width + 20,
        height: math.max(size.height - 26, height),
      ),
      Paint()..color = AppColors.black.withValues(alpha: opacity),
    );
    canvas
      ..save()
      ..translate(middle.dx - width / 2, middle.dy - height / 2)
      ..scale(scale);
    text.paint(canvas, Offset.zero);
    canvas.restore();
    text.dispose();
  }

  void _paintHandle(Canvas canvas, double size) {
    final left =
        (handle.value.left * devicePixelRatio).round() / devicePixelRatio;
    canvas.drawRect(
      Rect.fromLTWH(left, 0, size, size),
      Paint()
        ..color = AppColors.white
        ..isAntiAlias = false,
    );
    const dot = 3.0;
    final top = size / 2 - slideArrow.length * dot / 2;
    final ink = Paint()
      ..color = AppColors.black
      ..isAntiAlias = false;
    for (final arrow in const [12.0, 24.0]) {
      for (final (y, row) in slideArrow.indexed) {
        final start = row.indexOf('#');
        final count = row.lastIndexOf('#') - start + 1;
        canvas.drawRect(
          Rect.fromLTWH(
            left + arrow + start * dot,
            top + y * dot,
            count * dot,
            dot,
          ),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SlideBarPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}
