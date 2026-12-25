import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/text_row.dart';
import 'widgets/semester_end_row.dart';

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

  /// The end of the month in 4 months.
  DateTime get _likelyEnd {
    final now = _attendance.now;
    return DateTime.utc(now.year, now.month + 5, 0);
  }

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
    return EditPage(
      line1: 'Almost there,',
      line2: 'three small things.',
      rows: [
        TextRow(title: 'Name', controller: _name),
        TextRow(title: 'Class', controller: _class, isLast: true),
        SemesterEndRow(
          ends: _ends,
          likelyEnd: _likelyEnd,
          onChanged: (date) => setState(() => _ends = date),
        ),
      ],
      buttons: [
        AppButton(_attendance.introDone ? 'Save' : 'Done', onPressed: _save),
      ],
    );
  }
}
