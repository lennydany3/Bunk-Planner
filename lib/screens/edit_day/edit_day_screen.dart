import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../utils/dates.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/line_row.dart';

/// The classes of one weekday.
class EditDayScreen extends StatelessWidget {
  const EditDayScreen({super.key, required this.weekday});

  final int weekday;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final navigator = Navigator.of(context);
    return EditPage(
      line1: '${nameOfWeekday(weekday)},',
      line2: 'what do you have?',
      rows: [
        for (final slot in attendance.classesOn(weekday))
          LineRow(
            height: 56,
            leading: clockTime(slot.startMinute),
            leadingWidth: 72,
            title: attendance.subjectOf(slot).name,
            trailing: '${slot.endMinute - slot.startMinute} min',
            onTap: () => navigator.pushNamed(
              AppRoutes.editClass,
              arguments: (weekday: weekday, slot: slot),
            ),
          ),
      ],
      buttons: [
        // Without subjects there is nothing to add yet.
        if (attendance.subjects.isNotEmpty)
          AppButton.outlined(
            'Add class',
            onPressed: () => navigator.pushNamed(
              AppRoutes.editClass,
              arguments: (weekday: weekday, slot: null),
            ),
          ),
        AppButton('Done', onPressed: navigator.pop),
      ],
    );
  }
}
