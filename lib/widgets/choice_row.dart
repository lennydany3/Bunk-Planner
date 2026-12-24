import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import 'line_row.dart';

/// One of several, with a square that is white when it is the picked one.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow(
    this.title, {
    super.key,
    this.leading,
    required this.isPicked,
    required this.onTap,
  });

  final String title;
  final String? leading;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LineRow(
      height: 68,
      leading: leading,
      leadingWidth: 68,
      title: title,
      fitTitle: true,
      color: isPicked ? AppColors.white : AppColors.greyHeadline,
      selected: isPicked,
      onTap: onTap,
      end: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: isPicked ? AppColors.white : AppColors.black,
            border: Border.all(
              color: isPicked ? AppColors.white : AppColors.greyHeadline,
            ),
          ),
        ),
      ),
    );
  }
}
