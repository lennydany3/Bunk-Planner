import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../providers/attendance_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/answers.dart';
import '../../../utils/dates.dart';
import '../../../utils/week_grid_frame.dart';
import '../../../utils/week_view.dart';
import '../../../widgets/week_grid.dart';
import '../../../widgets/week_grid_cell.dart';
import '../../../widgets/week_grid_dots.dart';
import 'week_table_cell.dart';

/// Everything that is drawn at [scale]: times, breaks, classes and the line
/// for the time it is now.
class WeekTableBody extends StatelessWidget {
  const WeekTableBody({
    super.key,
    required this.scale,
    required this.week,
    required this.chosen,
    required this.onChoose,
  });

  final WeekScale scale;
  final List<WeekBlock> week;
  final WeekBlock? chosen;
  final ValueChanged<WeekBlock> onChoose;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final periods = attendance.savedWeek.periods;
    final today = attendance.todayWeekday;
    final days = attendance.daysInWeek;
    final holidays = attendance.holidaysThisWeek;

    final clock = attendance.now;
    final minute = clock.hour * 60 + clock.minute;
    final showsNow =
        minute >= scale.start &&
        minute < scale.end &&
        today <= days &&
        !holidays.contains(today);
    final style = AppTextStyles.grid;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;

    // Null for classes that are not to come.
    final canSkip = {
      for (final b in week)
        if (b.status == WeekStatus.coming)
          b.recordId: attendance.resultForBlock(b),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final column = (constraints.maxWidth - GridSize.timeColumn) / days;
        double left(int weekday) =>
            GridSize.timeColumn + (weekday - 1) * column;
        Rect area(WeekBlock b) => Rect.fromLTRB(
          left(b.date.weekday),
          scale.y(b.startMinute),
          left(b.date.weekday + 1),
          scale.y(b.endMinute),
        );
        return Stack(
          children: [
            Positioned.fill(
              child: WeekGridDots(
                blocks: [
                  for (final b in week)
                    _dots(
                      b,
                      area(b),
                      isToday: b.date.weekday == today,
                      canSkip: (canSkip[b.recordId]?.skipsLeft ?? 0) > 0,
                    ),
                ],
                timeMark: showsNow
                    ? Rect.fromLTWH(
                        left(today),
                        scale.y(minute) + 4,
                        column - WeekGridCell.gap,
                        4.5,
                      )
                    : null,
              ),
            ),
            for (final start in startTimes(
              scale,
              blocks: week,
              periods: periods,
              apart: line,
              now: showsNow ? minute : null,
            ))
              _TimeText(start, top: scale.y(start) + 1),
            if (showsNow)
              _TimeText(minute, top: scale.y(minute) - 2, isNow: true),
            for (final gap in namedGaps(
              scale,
              periods: periods,
              firstDay: week.where((b) => b.date.weekday == DateTime.monday),
            ))
              Positioned(
                left: left(1),
                width: column * 2,
                top: scale.y(gap.from) - WeekGridCell.gap,
                height: scale.y(gap.to) - scale.y(gap.from) + WeekGridCell.gap,
                child: GridText(
                  gap.name,
                  color: AppColors.greyHeadline,
                  alignment: Alignment.centerLeft,
                ),
              ),
            for (final day in holidays)
              if (day <= days)
                Positioned(
                  left: left(day),
                  width: column - WeekGridCell.gap,
                  top: 9,
                  child: GridText(
                    'holiday',
                    color: AppColors.greyText,
                    semanticLabel: '${nameOfWeekday(day)}, holiday',
                  ),
                ),
            for (final b in week)
              Positioned.fromRect(
                rect: area(b),
                child: WeekTableCell(
                  block: b,
                  answer: weekStatus(b.status, canSkip[b.recordId]),
                  isChosen: b.recordId == chosen?.recordId,
                  color: _textColor(
                    b,
                    isToday: b.date.weekday == today,
                    canSkip: (canSkip[b.recordId]?.skipsLeft ?? 0) > 0,
                  ),
                  onTap: () => onChoose(b),
                ),
              ),
          ],
        );
      },
    );
  }

  static GridDotsBlock _dots(
    WeekBlock b,
    Rect area, {
    required bool isToday,
    required bool canSkip,
  }) => (
    rect: Rect.fromLTRB(
      area.left,
      area.top,
      area.right - WeekGridCell.gap,
      area.bottom - WeekGridCell.gap,
    ),
    look: switch (b.status) {
      WeekStatus.coming => isToday ? BlockLook.solid : BlockLook.rising,
      WeekStatus.skipped => BlockLook.striped,
      WeekStatus.over ||
      WeekStatus.cancelled ||
      WeekStatus.onDuty => BlockLook.outline,
    },
    color: b.status != WeekStatus.coming
        ? AppColors.gridBorder
        : canSkip
        ? AppColors.yellow
        : AppColors.blue,
    id: b.recordId,
    phase: b.date.weekday - 1,
  );

  static Color _textColor(
    WeekBlock b, {
    required bool isToday,
    required bool canSkip,
  }) => switch (b.status) {
    WeekStatus.coming => isToday && canSkip ? AppColors.black : AppColors.white,
    WeekStatus.skipped => AppColors.greyText,
    WeekStatus.over ||
    WeekStatus.cancelled ||
    WeekStatus.onDuty => AppColors.greyHeadline,
  };
}

class _TimeText extends StatelessWidget {
  const _TimeText(this.minute, {required this.top, this.isNow = false});

  final int minute;
  final double top;
  final bool isNow;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    top: top,
    width: GridSize.timeColumn - 2,
    child: GridText(
      clockTime(minute),
      color: isNow ? AppColors.white : AppColors.greyText,
      alignment: Alignment.centerLeft,
      semanticLabel: isNow ? 'Now ${clockTime(minute)}' : null,
    ),
  );
}
