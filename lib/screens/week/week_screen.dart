import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../utils/answers.dart';
import '../../utils/week_view.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import '../../widgets/week_grid.dart';
import 'widgets/week_details.dart';
import 'widgets/week_table.dart';

/// The timetable of this week, with the answer for every class.
class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key, required this.backTo});

  /// Name of the page this was opened from.
  final String backTo;

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  /// Below this the legend scrolls with the grid.
  static const _roomForLegend = 420.0;

  /// The record id of the class that was tapped.
  String? _chosen;

  /// Moves the line for the time.
  late Timer _minute;

  @override
  void initState() {
    super.initState();
    _waitForNextMinute();
  }

  void _waitForNextMinute() {
    final second = context.read<AttendanceProvider>().now.second;
    _minute = Timer(
      Duration(seconds: 60 - second),
      () => setState(_waitForNextMinute),
    );
  }

  @override
  void dispose() {
    _minute.cancel();
    super.dispose();
  }

  void _open(String route, {Object? arguments}) =>
      Navigator.of(context).pushNamed(route, arguments: arguments);

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final week = attendance.week;
    final chosen =
        week.where((b) => b.recordId == _chosen).firstOrNull ??
        attendance.firstOf(week);
    return AppPage(
      child: PageFrame(
        topLeft: TextAction.back(
          widget.backTo,
          onTap: () => Navigator.of(context).pop(),
        ),
        topRight: TextAction(
          'Edit',
          underlined: true,
          onTap: () => _open(AppRoutes.fillWeek),
        ),
        headline: Headline(
          'Your week,',
          weekHeadline(attendance.skipsIn(week)),
        ),
        headlineGap: 28,
        contentScrolls: false,
        content: LayoutBuilder(
          builder: (context, constraints) {
            final isRoomy = constraints.maxHeight >= _roomForLegend;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WeekGridDays(
                  dayCount: attendance.daysInWeek,
                  today: attendance.todayWeekday,
                ),
                Expanded(
                  child: WeekTable(
                    week: week,
                    chosen: chosen,
                    onChoose: (WeekBlock b) =>
                        setState(() => _chosen = b.recordId),
                    below: isRoomy ? null : const WeekLegend(),
                  ),
                ),
                SizedBox(height: isRoomy ? 18 : 8),
                WeekDetails(block: chosen),
                if (isRoomy) const WeekLegend(),
              ],
            );
          },
        ),
        bottom: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 34),
          child: SizedBox(
            width: double.infinity,
            child: AppButton.outlined(
              'Share timetable',
              onPressed: () => _open(AppRoutes.share, arguments: 'Week'),
            ),
          ),
        ),
      ),
    );
  }
}
