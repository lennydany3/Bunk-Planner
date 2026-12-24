import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'line_row.dart';
import 'stepper_button.dart';
import 'tap_target.dart';

/// A list row with a value to change with "-" and "+".
class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.title,
    required this.value,
    required this.onLess,
    required this.onMore,
    this.boxed = false,
    this.onTitle,
    this.titleHint,
  });

  final String title;
  final String value;
  final VoidCallback onLess;
  final VoidCallback onMore;

  /// The higher row with boxes around the buttons.
  final bool boxed;

  /// Runs when the title is tapped.
  final VoidCallback? onTitle;

  /// Tells screen readers what [onTitle] does.
  final String? titleHint;

  @override
  Widget build(BuildContext context) {
    final titleText = Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          title,
          maxLines: 1,
          style: AppTextStyles.row.copyWith(
            color: boxed ? AppColors.white : AppColors.greyHeadline,
          ),
        ),
      ),
    );
    return Container(
      height: boxed ? 60 : 56,
      decoration: const BoxDecoration(border: Border(bottom: LineRow.line)),
      child: Row(
        children: [
          if (onTitle case final onTitle?)
            TapTarget(
              semanticLabel: [title, ?titleHint].join(', '),
              onActivate: onTitle,
              child: titleText,
            )
          else
            titleText,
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
          SizedBox(width: boxed ? 8 : 4),
          StepperButton(
            '-',
            semanticLabel: '$title, less',
            onTap: onLess,
            boxed: boxed,
          ),
          if (boxed) const SizedBox(width: 8),
          StepperButton(
            '+',
            semanticLabel: '$title, more',
            onTap: onMore,
            boxed: boxed,
          ),
        ],
      ),
    );
  }
}
