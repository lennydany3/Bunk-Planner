import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_button.dart';

/// A question in the place of the buttons at the bottom of a page.
class AskBar extends StatelessWidget {
  const AskBar({
    super.key,
    required this.question,
    required this.yes,
    required this.onYes,
    required this.no,
    required this.onNo,
  });

  final String question;

  /// The choice that loses something.
  final String yes;
  final VoidCallback onYes;
  final String no;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            question,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 8,
          children: [
            Expanded(child: AppButton.outlined(yes, onPressed: onYes)),
            Expanded(child: AppButton(no, onPressed: onNo)),
          ],
        ),
      ],
    );
  }
}
