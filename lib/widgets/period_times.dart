import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../utils/dates.dart';
import 'week_grid_cell.dart';

/// When a period starts, and below it when it ends.
class PeriodTimes extends StatelessWidget {
  const PeriodTimes({super.key, required this.start, this.end});

  final int start;

  /// Null if there is no room for it.
  final int? end;

  @override
  Widget build(BuildContext context) {
    final from = clockTime(start);
    final to = end == null ? null : clockTime(end!);
    return Semantics(
      label: to == null ? from : '$from to $to',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridText(from, color: AppColors.greyText),
            if (to != null) GridText(to, color: AppColors.greyHeadline),
          ],
        ),
      ),
    );
  }
}
