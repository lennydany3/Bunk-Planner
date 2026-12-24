import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/tap_target.dart';

/// A small button for the debug page.
class CheckButton extends StatelessWidget {
  const CheckButton(
    this.label, {
    super.key,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      semanticLabel: label,
      selected: selected,
      onActivate: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.white : AppColors.black,
          border: Border.all(color: AppColors.greyHeadline),
        ),
        child: Text(
          label,
          style: AppTextStyles.label.copyWith(
            color: selected ? AppColors.black : AppColors.white,
          ),
        ),
      ),
    );
  }
}
