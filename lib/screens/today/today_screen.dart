import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/answers.dart';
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
    if (attendance.data.today.isEmpty) return DotTone.skip;
    return _answer(attendance).canSkip ? DotTone.skip : DotTone.go;
  }

  static Answer _answer(AttendanceProvider attendance) {
    final subject = attendance.data.today[attendance.focus].subject;
    return todayAnswer(
      subject,
      attendance.resultFor(subject),
      skipped: attendance.isSkipped(attendance.focus),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final data = attendance.data;
    // The empty state is not designed yet. It comes in Phase 5.
    if (data.today.isEmpty) return const SizedBox.shrink();

    final focus = attendance.focus;
    final answer = _answer(attendance);
    final tone = toneOf(attendance);
    return PageFrame(
      topLeft: Text(
        '${data.weekday} ${data.today[focus].time}',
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
          for (final (i, c) in data.today.indexed)
            LineRow(
              height: 48,
              leading: c.time,
              leadingWidth: 72,
              title: c.subject,
              trailing: todayStatus(
                attendance.resultFor(c.subject),
                skipped: attendance.isSkipped(i),
              ),
              color: i == focus ? AppColors.white : AppColors.greyHeadline,
              selected: i == focus,
              onTap: () => attendance.focusOn(i),
            ),
        ],
      ),
      bottom: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: attendance.isSkipped(focus)
            ? AppButton.outlined('Undo', onPressed: attendance.undoFocused)
            : SlideBar(
                label: answer.canSkip
                    ? 'Slide to skip'
                    : 'Slide to skip anyway',
                tone: tone,
                onSlid: attendance.skipFocused,
              ),
      ),
    );
  }
}
