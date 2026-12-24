import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/answers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import 'widgets/subject_details.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  /// One number moves between rows, so it breaks up into the next one.
  final _number = GlobalKey();

  /// The open row, or null. The first subject starts open.
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    if (attendance.subjects.isEmpty) return EmptyState.noSubjects(context);
    return PageFrame(
      headline: Row(
        children: [
          const Expanded(child: Headline('Skips left', null)),
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 8),
            child: TextAction(
              'Share timetable',
              style: AppTextStyles.button,
              underlined: true,
              onTap: () =>
                  Navigator.of(context)
                      .pushNamed(AppRoutes.share, arguments: 'Subjects'),
            ),
          ),
        ],
      ),
      headlineGap: 20,
      content: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: LineRow.line)),
        child: Padding(
          padding: const EdgeInsets.only(top: 1, bottom: 12),
          child: Column(
            children: [
              for (final (i, subject) in attendance.subjects.indexed) ...[
                LineRow(
                  height: 56,
                  leading: '${i + 1}'.padLeft(2, '0'),
                  leadingStyle: AppTextStyles.label,
                  title: subject.name,
                  trailing: subjectStatus(attendance.resultFor(subject)),
                  color: i == _open ? AppColors.white : AppColors.greyHeadline,
                  expanded: i == _open,
                  onTap: () => setState(() => _open = i == _open ? null : i),
                ),
                if (i == _open)
                  SubjectDetails(
                    result: attendance.resultFor(subject),
                    numberKey: _number,
                    onUndo: attendance.canUndoAdded(subject)
                        ? () => attendance.undoAdded(subject)
                        : null,
                    onAttended: () =>
                        attendance.addClass(subject, attended: true),
                    onMissed: () =>
                        attendance.addClass(subject, attended: false),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
