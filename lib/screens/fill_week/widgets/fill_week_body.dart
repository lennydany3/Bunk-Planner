import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../models/week_class.dart';
import '../../../providers/week_editor.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/dates.dart';
import '../../../widgets/line_row.dart';
import '../../../widgets/week_grid.dart';
import 'subject_buttons.dart';

/// The grid with the subject buttons below. When there is little height, only
/// the grid scrolls: the day names and the buttons stay.
class FillWeekBody extends StatelessWidget {
  const FillWeekBody({
    super.key,
    required this.onTap,
    required this.onHold,
    required this.onJoin,
    required this.onEdit,
  });

  /// From here on there is room for the hints below the buttons.
  static const _roomForHints = 530.0;

  final void Function(int weekday, int row) onTap;
  final void Function(int weekday, int row) onHold;
  final void Function(int weekday, int from, int to) onJoin;
  final ValueChanged<WeekClass> onEdit;

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<WeekEditor>();
    final draft = editor.draft;
    final others = draft.atOtherTimes;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isRoomy = constraints.maxHeight >= _roomForHints;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WeekGridDays(dayCount: draft.dayCount),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WeekGrid(
                      draft: draft,
                      chosen: editor.chosen,
                      subjectOf: editor.subject,
                      onTap: onTap,
                      onHold: onHold,
                      onJoin: onJoin,
                    ),
                    if (others.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'At other times',
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.greyText,
                        ),
                      ),
                      for (final c in others)
                        LineRow(
                          height: 48,
                          leading:
                              '${shortNameOfWeekday(c.weekday)} '
                              '${clockTime(c.startMinute)}',
                          leadingWidth: 100,
                          title: editor.subject(c.subjectId).name,
                          onTap: () => onEdit(c),
                        ),
                    ],
                    if (!isRoomy) const _Hints(),
                  ],
                ),
              ),
            ),
            SizedBox(height: isRoomy ? 20 : 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(96, constraints.maxHeight * 0.3),
              ),
              child: const SingleChildScrollView(child: SubjectButtons()),
            ),
            if (isRoomy) const _Hints(),
          ],
        );
      },
    );
  }
}

class _Hints extends StatelessWidget {
  const _Hints();

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.grid.copyWith(color: AppColors.greySoft);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text('Tap again to clear.', style: style),
          Text('For a lab, hold and drag down.', style: style),
        ],
      ),
    );
  }
}
