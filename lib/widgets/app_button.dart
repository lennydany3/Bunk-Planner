import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tap_target.dart';

/// A square button. The main one is white, the second one outlined.
class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.height = 56,
    this.semanticLabel,
  }) : outlined = false,
       fill = AppColors.white,
       style = null;

  const AppButton.outlined(
    this.label, {
    super.key,
    required this.onPressed,
    this.height = 56,
    this.semanticLabel,
    this.fill = AppColors.black,
    this.style,
  }) : outlined = true;

  final String label;
  final VoidCallback onPressed;
  final double height;
  final String? semanticLabel;
  final bool outlined;
  final Color fill;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      semanticLabel: semanticLabel ?? label,
      onActivate: onPressed,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: fill,
          border: outlined ? Border.all(color: AppColors.greyHeadline) : null,
        ),
        child: Center(
          widthFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: (style ?? AppTextStyles.button).copyWith(
                color: outlined ? AppColors.white : AppColors.black,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
