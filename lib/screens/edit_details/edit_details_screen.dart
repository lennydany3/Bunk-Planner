import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../utils/dates.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/stepper_row.dart';
import '../../widgets/text_action.dart';
import '../../widgets/text_row.dart';

/// Name, class and the last day of the semester. All can stay empty.
class EditDetailsScreen extends StatefulWidget {
  const EditDetailsScreen({super.key});

  @override
  State<EditDetailsScreen> createState() => _EditDetailsScreenState();
}

class _EditDetailsScreenState extends State<EditDetailsScreen> {
  late final AttendanceProvider _attendance = context.read();
  late final _name = TextEditingController(text: _attendance.personName);
  late final _class = TextEditingController(text: _attendance.className);
  late DateTime? _ends = _attendance.semesterEnds;

  @override
  void dispose() {
    _name.dispose();
    _class.dispose();
    super.dispose();
  }

  /// The first tap only sets a likely day: the end of the month in 4 months.
  void _change(DateTime Function(DateTime date) next) => setState(() {
    final now = _attendance.now;
    final ends = _ends;
    _ends = ends == null
        ? DateTime.utc(now.year, now.month + 5, 0)
        : next(ends);
  });

  void _save() {
    _attendance.saveDetails(
      personName: _name.text,
      className: _class.text,
      semesterEnds: _ends,
    );
    final navigator = Navigator.of(context);
    if (_attendance.introDone) {
      navigator.pop();
    } else {
      _attendance.finishIntro();
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ends = _ends;
    return EditPage(
      line1: 'Almost there,',
      line2: 'two small things.',
      rows: [
        TextRow(title: 'Name', controller: _name),
        TextRow(title: 'Class', controller: _class, isLast: true),
        StepperRow(
          title: 'Last month',
          value: ends == null ? 'not set' : monthAndYear(ends),
          onLess: () => _change((date) => addMonths(date, -1)),
          onMore: () => _change((date) => addMonths(date, 1)),
        ),
        StepperRow(
          title: 'Last day',
          value: ends == null
              ? 'not set'
              : '${shortWeekdayName(ends)} ${dayAndMonth(ends)}',
          onLess: () => _change((date) => addDays(date, -1)),
          onMore: () => _change((date) => addDays(date, 1)),
        ),
      ],
      note: ends == null
          ? null
          : Align(
              alignment: Alignment.centerLeft,
              child: TextAction(
                'No end date',
                underlined: true,
                onTap: () => setState(() => _ends = null),
              ),
            ),
      buttons: [
        AppButton(_attendance.introDone ? 'Save' : 'Done', onPressed: _save),
      ],
    );
  }
}
