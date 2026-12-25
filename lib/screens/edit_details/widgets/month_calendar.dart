import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/dates.dart';
import '../../../widgets/tap_target.dart';
import '../../../widgets/text_action.dart';

/// One month to pick a day from. Weeks start on Monday.
class MonthCalendar extends StatefulWidget {
  const MonthCalendar({
    super.key,
    required this.opensOn,
    required this.picked,
    required this.onPick,
  });

  /// Any day of the month to show first.
  final DateTime opensOn;
  final DateTime? picked;
  final ValueChanged<DateTime> onPick;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  /// The first day of the month on screen.
  late DateTime _month = DateTime.utc(
    widget.opensOn.year,
    widget.opensOn.month,
  );

  void _move(int months) => setState(() => _month = addMonths(_month, months));

  @override
  Widget build(BuildContext context) {
    final before = _month.weekday - 1;
    final days = DateTime.utc(_month.year, _month.month + 1, 0).day;
    final weeks = (before + days + 6) ~/ 7;
    return Column(
      children: [
        Row(
          children: [
            TextAction(
              '<',
              semanticLabel: 'Month before',
              alignment: Alignment.centerLeft,
              onTap: () => _move(-1),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  monthAndYear(_month),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.button.copyWith(color: AppColors.white),
                ),
              ),
            ),
            TextAction(
              '>',
              semanticLabel: 'Month after',
              onTap: () => _move(1),
            ),
          ],
        ),
        const _WeekdayLetters(),
        for (var week = 0; week < weeks; week++)
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: switch (week * 7 + i - before + 1) {
                    final day when day >= 1 && day <= days => _Day(
                      date: addDays(_month, day - 1),
                      picked: widget.picked,
                      onPick: widget.onPick,
                    ),
                    _ => const SizedBox(height: 44),
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _WeekdayLetters extends StatelessWidget {
  const _WeekdayLetters();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var weekday = 1; weekday <= 7; weekday++)
            Expanded(
              child: Text(
                nameOfWeekday(weekday)[0],
                textAlign: TextAlign.center,
                style: AppTextStyles.label.copyWith(color: AppColors.greyText),
              ),
            ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.date, required this.picked, required this.onPick});

  final DateTime date;
  final DateTime? picked;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final isPicked = date == picked;
    return TapTarget(
      semanticLabel: '${weekdayName(date)} ${date.day} ${monthAndYear(date)}',
      selected: isPicked,
      onActivate: () => onPick(date),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        color: isPicked ? AppColors.white : null,
        child: Text(
          '${date.day}',
          maxLines: 1,
          style: AppTextStyles.button.copyWith(
            color: isPicked ? AppColors.black : AppColors.white,
          ),
        ),
      ),
    );
  }
}
