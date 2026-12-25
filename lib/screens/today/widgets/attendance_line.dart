import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/answers.dart';
import '../../../utils/attendance_calculator.dart';

/// The percentage of a subject under the headline, and what a skip makes of it.
class AttendanceLine extends StatelessWidget {
  const AttendanceLine({super.key, required this.now, required this.afterSkip});

  final AttendanceResult now;

  /// Null if there is nothing to skip.
  final AttendanceResult? afterSkip;

  @override
  Widget build(BuildContext context) {
    final text = attendanceLine(now, afterSkip);
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        style: AppTextStyles.note.copyWith(color: AppColors.greyNote),
      ),
    );
  }
}
