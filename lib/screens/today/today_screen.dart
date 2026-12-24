import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/today_class.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/answers.dart';
import '../../utils/dates.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/slide_bar.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.isOpen, this.pictureKey});

  /// Whether this tab is showing and may use the shared picture.
  final bool isOpen;
  final Key? pictureKey;

  /// The colour of today's answer, also used by the tab bar.
  static DotTone toneOf(AttendanceProvider attendance) {
    final focus = attendance.focused;
    if (focus == null) return DotTone.skip;
    return _answer(attendance, focus).canSkip ? DotTone.skip : DotTone.go;
  }

  static Answer _answer(AttendanceProvider attendance, TodayClass c) =>
      todayAnswer(
        c.subject.name,
        attendance.resultForClass(c),
        skipped: c.isSkipped,
      );

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();

    final focus = attendance.focused;
    // The empty state is not designed yet. It comes in Phase 5.
    if (focus == null) return const SizedBox.shrink();

    final answer = _answer(attendance, focus);
    final tone = toneOf(attendance);
    return PageFrame(
      topLeft: Text(
        '${attendance.weekday} ${clockTime(focus.slot.startMinute)}',
        style: AppTextStyles.label.copyWith(color: AppColors.greyText),
      ),
      headline: Headline(answer.line1, answer.line2),
      picture: isOpen
          ? DotPicture(
              key: pictureKey,
              scene: ClipScene(answer.clip),
              tone: tone,
              semanticLabel: answer.clip.description,
            )
          : const SizedBox.shrink(),
      contentGap: 11,
      content: Column(
        children: [
          for (final c in attendance.today)
            LineRow(
              height: 48,
              leading: clockTime(c.slot.startMinute),
              leadingWidth: 72,
              title: c.subject.name,
              trailing: todayStatus(attendance.resultForClass(c), c.status),
              color: c.slot.id == focus.slot.id
                  ? AppColors.white
                  : AppColors.greyHeadline,
              selected: c.slot.id == focus.slot.id,
              onTap: () => attendance.focusOn(c),
            ),
        ],
      ),
      bottom: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: focus.isSkipped
            ? AppButton.outlined(
                'Undo',
                onPressed: () => attendance.undoSkip(focus),
              )
            : SlideBar(
                label: answer.canSkip
                    ? 'Slide to skip'
                    : 'Slide to skip anyway',
                tone: tone,
                onSlid: () => attendance.skip(focus),
              ),
      ),
    );
  }
}
