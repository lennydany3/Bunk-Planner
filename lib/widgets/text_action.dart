import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tap_target.dart';

/// Tappable text such as "Skip intro", "More" or "< Subjects".
class TextAction extends StatelessWidget {
  const TextAction(
    this.text, {
    super.key,
    required this.onTap,
    this.style,
    this.color = AppColors.white,
    this.underlined = false,
    this.selected,
    this.alignment = Alignment.centerRight,
    this.semanticLabel,
  });

  /// The label that goes back to [page].
  const TextAction.back(String page, {super.key, required this.onTap})
    : text = '< $page',
      style = null,
      color = AppColors.white,
      underlined = false,
      selected = null,
      alignment = Alignment.centerLeft,
      semanticLabel = 'Back to $page';

  final String text;
  final VoidCallback onTap;
  final TextStyle? style;
  final Color color;
  final bool underlined;

  /// For a choice. The selected one is black on white.
  final bool? selected;
  final Alignment alignment;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isSelected = selected ?? false;
    return TapTarget(
      semanticLabel: semanticLabel ?? text,
      selected: selected,
      onActivate: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Align(
          alignment: alignment,
          widthFactor: 1,
          heightFactor: 1,
          child: CustomPaint(
            painter: isSelected ? _SelectedBox(color) : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: underlined && !isSelected
                    ? Border(bottom: BorderSide(color: color))
                    : null,
              ),
              child: Text(
                text,
                maxLines: 1,
                style: (style ?? AppTextStyles.label).copyWith(
                  color: isSelected ? AppColors.black : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reaches outside the text, so that nothing moves.
class _SelectedBox extends CustomPainter {
  const _SelectedBox(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect((Offset.zero & size).inflate(5), Paint()..color = color);

  @override
  bool shouldRepaint(_SelectedBox oldDelegate) => oldDelegate.color != color;
}
