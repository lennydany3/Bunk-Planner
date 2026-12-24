import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/dates.dart';
import '../../../utils/week_view.dart';
import '../../../widgets/tap_target.dart';
import '../../../widgets/week_grid_cell.dart';

/// The text and the touch area of one class of the week.
class WeekTableCell extends StatelessWidget {
  const WeekTableCell({
    super.key,
    required this.block,
    required this.answer,
    required this.color,
    required this.isChosen,
    required this.onTap,
  });

  final WeekBlock block;

  /// For screen readers, because the block shows it as a colour.
  final String answer;
  final Color color;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final code = GridText(
      block.subject.code,
      color: color,
      isCrossedOut: block.status == WeekStatus.cancelled,
    );
    return TapTarget(
      semanticLabel: [
        weekdayName(block.date),
        '${clockTime(block.startMinute)} to ${clockTime(block.endMinute)}',
        block.subject.name,
        answer,
      ].join(', '),
      selected: isChosen,
      onActivate: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 9, WeekGridCell.gap + 2, 0),
        child: Align(
          alignment: Alignment.topCenter,
          child: block.status == WeekStatus.skipped
              // Keeps the stripes away from the text.
              ? SizedBox(
                  width: double.infinity,
                  child: ColoredBox(color: AppColors.black, child: code),
                )
              : code,
        ),
      ),
    );
  }
}
