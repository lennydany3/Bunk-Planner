import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/reminders.dart';
import '../../providers/week_editor.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/dates.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';

class ProfileMoreScreen extends StatefulWidget {
  const ProfileMoreScreen({super.key});

  @override
  State<ProfileMoreScreen> createState() => _ProfileMoreScreenState();
}

class _ProfileMoreScreenState extends State<ProfileMoreScreen> {
  /// Deleting needs a second tap.
  bool _confirming = false;

  void _open(String route, {Object? arguments}) {
    setState(() => _confirming = false);
    Navigator.of(context).pushNamed(route, arguments: arguments);
  }

  void _delete() {
    if (!_confirming) {
      setState(() => _confirming = true);
      return;
    }
    context.read<WeekEditor>().discard();
    context.read<AttendanceProvider>().deleteEverything();
    context.read<Reminders>().cancelAll();
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.intro, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final signedIn = attendance.signedIn;
    final ends = attendance.semesterEnds;
    void logIn() => _open(AppRoutes.login);
    void openDetails() => _open(AppRoutes.editDetails);

    // Help has no screen yet.
    final count = attendance.classCount;
    final rows = <(String, String, VoidCallback?)>[
      if (count == 0)
        (
          'Timetable',
          'add classes',
          () => _open(AppRoutes.classTimes, arguments: true),
        )
      else
        (
          'Timetable',
          count == 1 ? '1 class' : '$count classes',
          () => _open(AppRoutes.week, arguments: 'Profile'),
        ),
      ('Your details', attendance.personName, openDetails),
      ('Semester ends', ends == null ? '' : dayAndMonth(ends), openDetails),
      (
        'Share timetable',
        'QR code',
        () => _open(AppRoutes.share, arguments: 'Profile'),
      ),
      (
        'Backup',
        signedIn ? 'Google, on' : 'off, sign in',
        signedIn ? null : logIn,
      ),
      ('Help', 'v1.0', null),
    ];

    return AppPage(
      child: PageFrame(
        topLeft: TextAction.back(
          'Profile',
          onTap: () => Navigator.of(context).pop(),
        ),
        headline: const Headline('The small stuff,', 'out of your way.'),
        headlineGap: 28,
        content: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: LineRow.line)),
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Column(
              children: [
                for (final (title, value, onTap) in rows)
                  LineRow(
                    height: 68,
                    title: title,
                    titleStyle: AppTextStyles.bigRow,
                    fitTitle: true,
                    trailing: value,
                    trailingColor: AppColors.greyText,
                    onTap: onTap,
                  ),
              ],
            ),
          ),
        ),
        bottom: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 34),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: AppButton(
                  signedIn ? 'Log out' : 'Sign in',
                  onPressed: logIn,
                ),
              ),
              Expanded(
                child: AppButton.outlined(
                  _confirming ? 'Tap to confirm' : 'Delete data',
                  fill: _confirming ? AppColors.blue : AppColors.black,
                  onPressed: _delete,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
