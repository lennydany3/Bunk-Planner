import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/tap_target.dart';

/// One of two timetables. The picked one is black on white.
class CopyChoice extends StatelessWidget {
  const CopyChoice({
    super.key,
    required this.title,
    required this.facts,
    required this.changed,
    required this.isPicked,
    required this.onTap,
  });

  final String title;
  final String facts;
  final String changed;
  final bool isPicked;

  /// Null if there is nothing to pick.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final small = AppTextStyles.label.copyWith(
      color: isPicked ? AppColors.black : AppColors.greySoft,
    );
    final box = Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: isPicked ? AppColors.white : null,
        border: Border.all(
          color: isPicked ? AppColors.white : AppColors.greyHeadline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.bigRow.copyWith(
              color: isPicked ? AppColors.black : AppColors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(facts, style: small),
          Text(changed, style: small),
        ],
      ),
    );
    final label = '$title, $facts, $changed';
    if (onTap case final onTap?) {
      return TapTarget(
        semanticLabel: label,
        selected: isPicked,
        onActivate: onTap,
        child: box,
      );
    }
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: box,
    );
  }
}
