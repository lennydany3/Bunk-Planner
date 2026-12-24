import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../utils/dates.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/line_row.dart';

/// The days of the week with their number of classes.
class EditWeekScreen extends StatelessWidget {
  const EditWeekScreen({super.key});

  static String _classes(int n) => switch (n) {
    0 => 'none',
    1 => '1 class',
    _ => '$n classes',
  };

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final navigator = Navigator.of(context);
    final isSetup = !attendance.introDone;
    return EditPage(
      line1: 'When are they?',
      line2: 'Set it once.',
      rows: [
        for (var day = DateTime.monday; day <= DateTime.sunday; day++)
          if (attendance.classesOn(day).length case final count
              when count > 0 || day != DateTime.sunday)
            LineRow(
              height: 56,
              title: nameOfWeekday(day),
              trailing: _classes(count),
              onTap: () =>
                  navigator.pushNamed(AppRoutes.editDay, arguments: day),
            ),
      ],
      buttons: [
        AppButton(
          isSetup ? 'Continue' : 'Done',
          onPressed: isSetup
              ? () => navigator.pushNamed(AppRoutes.editDetails)
              : () => navigator.popUntil((route) => route.isFirst),
        ),
      ],
    );
  }
}
