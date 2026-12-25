import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/answers.dart';
import '../../utils/attendance_calculator.dart';
import '../../utils/dates.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import 'widgets/check_square.dart';

class DaysOffScreen extends StatelessWidget {
  const DaysOffScreen({super.key, required this.isOpen, this.pictureKey});

  /// Whether this tab is showing and may use the shared picture.
  final bool isOpen;
  final Key? pictureKey;

  /// The colour of the answer, also used by the tab bar.
  static DotTone toneOf(AttendanceProvider attendance) =>
      attendance.subjects.isEmpty ||
          attendance.daysOff.outcome == DaysOffOutcome.belowMinimum
      ? DotTone.go
      : DotTone.skip;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    if (attendance.subjects.isEmpty) {
      return EmptyState.noSubjects(
        context,
        isOpen: isOpen,
        pictureKey: pictureKey,
      );
    }
    final days = attendance.comingDays;
    final shortNames = [for (final day in days) shortWeekdayName(day)];
    final picked = attendance.pickedDays;
    final result = attendance.daysOff;
    final answer = daysOffAnswer(result, shortNames, picked);
    final below = daysOffBelow(result, attendance.minimum);
    final cost = daysOffCost(result);

    return PageFrame(
      topLeft: Text(
        attendance.comingIsNextWeek ? 'Next week' : 'This week',
        style: AppTextStyles.label.copyWith(color: AppColors.greyText),
      ),
      headline: Headline(answer.line1, answer.line2),
      picture: isOpen
          ? DotPicture(
              key: pictureKey,
              scene: ClipScene(answer.clip),
              tone: toneOf(attendance),
              semanticLabel: answer.clip.description,
            )
          : const SizedBox.shrink(),
      onPicture: _button(attendance, result, shortNames),
      contentGap: 15,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, day) in days.indexed)
            LineRow(
              height: 56,
              title: weekdayName(day),
              trailing: picked.contains(i) ? 'off' : 'class',
              end: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: CheckSquare(checked: picked.contains(i)),
              ),
              color: picked.contains(i)
                  ? AppColors.white
                  : AppColors.greyHeadline,
              selected: picked.contains(i),
              onTap: () => attendance.toggleDay(i),
            ),
          if (below.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                below,
                style: AppTextStyles.note.copyWith(color: AppColors.white),
              ),
            ),
          if (cost.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: below.isEmpty ? 16 : 4, bottom: 8),
              child: Text(
                cost,
                style: AppTextStyles.note.copyWith(color: AppColors.greyNote),
              ),
            ),
        ],
      ),
    );
  }

  static Widget? _button(
    AttendanceProvider attendance,
    DaysOffResult result,
    List<String> days,
  ) {
    switch (result.outcome) {
      case DaysOffOutcome.nothingPicked:
        return null;
      case DaysOffOutcome.safe || DaysOffOutcome.onlyJustSafe:
        return AppButton(
          attendance.daysSaved ? 'Saved' : 'Save days off',
          height: 48,
          onPressed: attendance.saveDays,
        );
      case DaysOffOutcome.belowMinimum:
        final better = attendance.betterDaysOff;
        if (better == null) return null;
        return AppButton(
          'Take ${joinDays(days, better)} only',
          height: 48,
          onPressed: () => attendance.pickOnly(better),
        );
    }
  }
}
