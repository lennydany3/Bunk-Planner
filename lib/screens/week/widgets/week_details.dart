import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../providers/attendance_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/answers.dart';
import '../../../utils/dates.dart';
import '../../../utils/week_view.dart';
import '../../../widgets/line_row.dart';

/// Name, answer, day and time of the chosen class.
class WeekDetails extends StatelessWidget {
  const WeekDetails({super.key, required this.block});

  /// Null in a week without classes.
  final WeekBlock? block;

  @override
  Widget build(BuildContext context) {
    final block = this.block;
    if (block == null) return const SizedBox.shrink();
    final attendance = context.watch<AttendanceProvider>();
    final status = weekStatus(
      block.status,
      block.status == WeekStatus.coming
          ? attendance.resultForBlock(block)
          : null,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        decoration: const BoxDecoration(border: Border(top: LineRow.line)),
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      block.subject.name,
                      maxLines: 1,
                      style: AppTextStyles.row.copyWith(color: AppColors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  status,
                  maxLines: 1,
                  style: AppTextStyles.button.copyWith(color: AppColors.white),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${shortWeekdayName(block.date)}, '
              '${clockTime(block.startMinute)} to '
              '${clockTime(block.endMinute)}',
              maxLines: 1,
              style: AppTextStyles.label.copyWith(color: AppColors.greyText),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the colours of the blocks mean.
class WeekLegend extends StatelessWidget {
  const WeekLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 16, bottom: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            _LegendItem('can skip', fill: AppColors.yellow),
            SizedBox(width: 28),
            _LegendItem('attend', fill: AppColors.blue),
            SizedBox(width: 20),
            _LegendItem('over'),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.word, {this.fill});

  final String word;

  /// Null for only a border.
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: fill,
            border: fill == null
                ? Border.all(color: AppColors.gridBorder, width: 1.5)
                : null,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          word,
          style: AppTextStyles.label.copyWith(color: AppColors.greySoft),
        ),
      ],
    );
  }
}
