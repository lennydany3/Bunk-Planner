import 'package:flutter/widgets.dart';

import '../config/app_constants.dart';
import '../models/shared_timetable.dart';
import '../models/subject.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/dates.dart';
import '../utils/week_view.dart';
import 'headline.dart';
import 'line_row.dart';
import 'page_frame.dart';
import 'period_times.dart';
import 'week_grid.dart';
import 'week_grid_cell.dart';

/// A shared timetable from top to bottom, for the image and the website. It
/// has no yellow or blue, because it says nothing about skipping.
class TimetablePicture extends StatelessWidget {
  const TimetablePicture({super.key, required this.timetable, this.today});

  final SharedTimetable timetable;

  /// The day that stands out. An image is for every day.
  final int? today;

  @override
  Widget build(BuildContext context) {
    final className = timetable.className.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PageFrame.sideMargin,
        28,
        PageFrame.sideMargin,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Headline(
            className.isEmpty ? 'The timetable,' : '$className,',
            'Monday to ${nameOfWeekday(timetable.dayCount)}.',
          ),
          const SizedBox(height: 28),
          WeekGridDays(dayCount: timetable.dayCount, today: today),
          TimetableClasses(timetable),
          const SizedBox(height: 24),
          DecoratedBox(
            decoration: const BoxDecoration(border: Border(top: LineRow.line)),
            child: Column(
              children: [
                for (final (:code, :name) in timetable.subjects)
                  if (name.isNotEmpty)
                    LineRow(
                      height: 44,
                      leading: code,
                      leadingWidth: 68,
                      leadingStyle: AppTextStyles.label.copyWith(
                        color: AppColors.greyText,
                      ),
                      title: name,
                      titleStyle: AppTextStyles.step,
                    ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Made with ${AppConstants.appName}',
            style: AppTextStyles.label.copyWith(color: AppColors.greyHeadline),
          ),
        ],
      ),
    );
  }
}

/// Times, breaks and classes to scale, like the week in the app.
class TimetableClasses extends StatelessWidget {
  const TimetableClasses(this.timetable, {super.key});

  static const _height = 440.0;
  static const _smallest = 44.0;

  /// Any week will do. This one starts on a Monday.
  static final _monday = DateTime.utc(2024);

  final SharedTimetable timetable;

  List<WeekBlock> _blocks() => [
    for (final (i, c) in timetable.classes.indexed)
      WeekBlock(
        recordId: '$i',
        date: addDays(_monday, c.weekday - 1),
        subject: Subject(
          id: c.subject,
          name: timetable.subjects[c.subject].name,
          code: timetable.subjects[c.subject].code,
        ),
        startMinute: c.time.startMinute,
        endMinute: c.time.endMinute,
        hours: 1,
        status: WeekStatus.coming,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks();
    final scale = WeekScale.fit(
      blocks: blocks,
      periods: timetable.periods,
      height: _height,
      smallest: _smallest,
    );
    final style = AppTextStyles.grid;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    final starts = startTimes(
      scale,
      blocks: blocks,
      periods: timetable.periods,
      apart: line,
    );
    final ends = endTimes(
      scale,
      starts: starts,
      blocks: blocks,
      periods: timetable.periods,
      line: line,
    );
    return SizedBox(
      height: scale.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final column =
              (constraints.maxWidth - GridSize.timeColumn) / timetable.dayCount;
          double left(int weekday) =>
              GridSize.timeColumn + (weekday - 1) * column;
          return Stack(
            children: [
              for (final (i, start) in starts.indexed)
                Positioned(
                  left: 0,
                  top: scale.y(start) + 1,
                  width: GridSize.timeColumn - 2,
                  child: PeriodTimes(start: start, end: ends[i]),
                ),
              for (final gap in namedGaps(
                scale,
                periods: timetable.periods,
                firstDay: blocks.where(
                  (b) => b.date.weekday == DateTime.monday,
                ),
              ))
                Positioned(
                  left: left(1),
                  width: column * 2,
                  top: scale.y(gap.from) - WeekGridCell.gap,
                  height:
                      scale.y(gap.to) - scale.y(gap.from) + WeekGridCell.gap,
                  child: GridText(
                    gap.name,
                    color: AppColors.greyHeadline,
                    alignment: Alignment.centerLeft,
                  ),
                ),
              for (final b in blocks)
                Positioned(
                  left: left(b.date.weekday),
                  width: column - WeekGridCell.gap,
                  top: scale.y(b.startMinute),
                  height:
                      scale.y(b.endMinute) -
                      scale.y(b.startMinute) -
                      WeekGridCell.gap,
                  child: _Class(b),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Class extends StatelessWidget {
  const _Class(this.block);

  final WeekBlock block;

  @override
  Widget build(BuildContext context) {
    final subject = block.subject;
    return Semantics(
      container: true,
      label: [
        weekdayName(block.date),
        '${clockTime(block.startMinute)} to ${clockTime(block.endMinute)}',
        if (subject.name.isEmpty) subject.code else subject.name,
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.gridBorder, width: 1.5),
        ),
        padding: const EdgeInsets.fromLTRB(2, 7.5, 2, 0),
        child: GridText(subject.code, color: AppColors.white),
      ),
    );
  }
}
