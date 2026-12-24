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

  /// Says what is still missing. Does nothing yet.
  const AppButton.waiting(this.label, {super.key, this.height = 56})
    : outlined = true,
      onPressed = null,
      semanticLabel = null,
      fill = AppColors.black,
      style = null;

  final String label;

  /// Null for [AppButton.waiting].
  final VoidCallback? onPressed;
  final double height;
  final String? semanticLabel;
  final bool outlined;
  final Color fill;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final onPressed = this.onPressed;
    final box = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: fill,
        border: outlined
            ? Border.all(
                color: onPressed == null
                    ? AppColors.tileBorder
                    : AppColors.greyHeadline,
              )
            : null,
      ),
      child: Center(
        widthFactor: 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: (style ?? AppTextStyles.button).copyWith(
              color: onPressed == null
                  ? AppColors.greyHeadline
                  : outlined
                  ? AppColors.white
                  : AppColors.black,
            ),
          ),
        ),
      ),
    );
    return onPressed == null
        ? Semantics(
            container: true,
            label: label,
            excludeSemantics: true,
            child: box,
          )
        : TapTarget(
            semanticLabel: semanticLabel ?? label,
            onActivate: onPressed,
            child: box,
          );
  }
}
