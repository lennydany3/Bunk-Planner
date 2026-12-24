import 'package:flutter/widgets.dart';

import '../models/subject.dart';
import '../models/week_class.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/dates.dart';
import 'line_row.dart';

/// Classes that do not fit into the rows of the grid, listed below it.
class OtherTimes extends StatelessWidget {
  const OtherTimes({
    super.key,
    required this.classes,
    required this.subjectOf,
    required this.onTap,
  });

  final List<WeekClass> classes;
  final Subject Function(int id) subjectOf;
  final ValueChanged<WeekClass> onTap;

  @override
  Widget build(BuildContext context) {
    if (classes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          'At other times',
          style: AppTextStyles.label.copyWith(color: AppColors.greyText),
        ),
        for (final c in classes)
          LineRow(
            height: 48,
            leading:
                '${shortNameOfWeekday(c.weekday)} '
                '${clockTime(c.startMinute)}',
            leadingWidth: 100,
            title: subjectOf(c.subjectId).name,
            onTap: () => onTap(c),
          ),
      ],
    );
  }
}
