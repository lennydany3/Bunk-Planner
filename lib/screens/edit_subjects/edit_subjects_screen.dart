import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/line_row.dart';

/// All subjects. The first step of typing in a timetable.
class EditSubjectsScreen extends StatelessWidget {
  const EditSubjectsScreen({super.key});

  static String _perWeek(int classes) =>
      classes == 0 ? 'no classes' : '$classes a week';

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final navigator = Navigator.of(context);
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
            trailing: _perWeek(attendance.classesPerWeek(subject)),
            onTap: () =>
                navigator.pushNamed(AppRoutes.editSubject, arguments: subject),
          ),
      ],
      buttons: [
        AppButton.outlined(
          'Add subject',
          onPressed: () => navigator.pushNamed(AppRoutes.editSubject),
        ),
        AppButton(
          'Continue',
          onPressed: () => navigator.pushNamed(AppRoutes.editWeek),
        ),
      ],
    );
  }
}
