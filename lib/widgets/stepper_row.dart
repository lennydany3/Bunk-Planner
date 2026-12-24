import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'line_row.dart';
import 'stepper_button.dart';

/// A list row with a value to change with "-" and "+".
class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.title,
    required this.value,
    required this.onLess,
    required this.onMore,
  });

  final String title;
  final String value;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: const BoxDecoration(border: Border(bottom: LineRow.line)),
      child: Row(
        children: [
          Text(
            title,
            maxLines: 1,
            style: AppTextStyles.row.copyWith(color: AppColors.greyHeadline),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  value,
                  maxLines: 1,
                  style: AppTextStyles.button.copyWith(color: AppColors.white),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          StepperButton('-', semanticLabel: '$title, less', onTap: onLess),
          StepperButton('+', semanticLabel: '$title, more', onTap: onMore),
        ],
      ),
    );
  }
}
