import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../models/subject.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/line_row.dart';

/// All subjects, to enter how many hours were held and attended.
class EditSubjectsScreen extends StatelessWidget {
  const EditSubjectsScreen({super.key});

  /// Hours first while setting up, because they are entered next.
  static String _hours(AttendanceProvider attendance, Subject subject) {
    final now = attendance.resultFor(subject);
    return now.held == 0 ? 'add hours' : '${now.attended} of ${now.held}';
  }

  static String _perWeek(int classes) =>
      classes == 0 ? 'no classes' : '$classes a week';

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final navigator = Navigator.of(context);
    final isSetup = !attendance.introDone;
    return EditPage(
      line1: 'What do you take?',
      line2: 'Add every subject.',
      rows: [
        for (final (i, subject) in attendance.subjects.indexed)
          LineRow(
            height: 56,
            leading: '${i + 1}'.padLeft(2, '0'),
            leadingStyle: AppTextStyles.label,
            title: subject.name,
            trailing: isSetup
                ? _hours(attendance, subject)
                : _perWeek(attendance.classesPerWeek(subject)),
            onTap: () =>
                navigator.pushNamed(AppRoutes.editSubject, arguments: subject),
          ),
      ],
      note: isSetup && attendance.subjects.isNotEmpty
          ? Text(
              'Tap a subject to add your hours so far.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.greySoft,
              ),
            )
          : null,
      buttons: [
        AppButton.outlined(
          'Add subject',
          onPressed: () => navigator.pushNamed(AppRoutes.editSubject),
        ),
        AppButton(
          isSetup ? 'Continue' : 'Timetable',
          onPressed: () => navigator.pushNamed(
            isSetup ? AppRoutes.editDetails : AppRoutes.fillWeek,
          ),
        ),
      ],
    );
  }
}
