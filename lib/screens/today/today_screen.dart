import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../models/class_record.dart';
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
import '../../widgets/empty_state.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/slide_bar.dart';
import '../../widgets/text_action.dart';
import 'widgets/attendance_line.dart';
import 'widgets/mark_actions.dart';
import 'widgets/went_buttons.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.isOpen, this.pictureKey});

  /// Whether this tab is showing and may use the shared picture.
  final bool isOpen;
  final Key? pictureKey;

  /// The colour of today's answer, also used by the tab bar.
  static DotTone toneOf(AttendanceProvider attendance) {
    if (attendance.subjects.isEmpty) return DotTone.go;
    final focus = attendance.focused;
    if (focus == null) return DotTone.skip;
    return _answer(attendance, focus).canSkip ? DotTone.skip : DotTone.go;
  }

  static Answer _answer(AttendanceProvider attendance, TodayClass c) {
    final name = c.subject.shortName;
    if (c.isCancelled) return cancelledAnswer(name);
    if (c.isOnDuty) return onDutyAnswer(name);
    final result = attendance.resultForClass(c);
    if (c.isWent) return wentAnswer(name, result);
    if (c.isAsking) {
      return askAnswer(name, result, isCounted: c.status != null);
    }
    return todayAnswer(name, result, skipped: c.isSkipped);
  }

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  MarkChoice? _picked;

  /// The class it was picked for. Another class starts without a choice.
  String? _pickedFor;

  @override
  void didUpdateWidget(TodayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isOpen) _picked = null;
  }

  void _pick(TodayClass focus, MarkChoice? choice) => setState(() {
    _picked = choice;
    _pickedFor = focus.recordId;
  });

  void _slid(
    AttendanceProvider attendance,
    TodayClass focus,
    MarkChoice? picked,
  ) {
    setState(() => _picked = null);
    switch (picked) {
      case null || MarkChoice.skipped:
        attendance.skip(focus);
      case MarkChoice.went:
        attendance.mark(focus, ClassStatus.attended);
      case MarkChoice.cancelled:
        attendance.mark(focus, ClassStatus.cancelled);
      case MarkChoice.onDuty:
        attendance.mark(focus, ClassStatus.onDuty);
      case MarkChoice.holiday:
        attendance.setHolidayToday(isHoliday: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TodayScreen(:isOpen, :pictureKey) = widget;
    final attendance = context.watch<AttendanceProvider>();

    final focus = attendance.focused;
    if (attendance.subjects.isEmpty) {
      return EmptyState.noSubjects(
        context,
        isOpen: isOpen,
        pictureKey: pictureKey,
      );
    }
    final openWeek = TextAction(
      'Week',
      underlined: true,
      onTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.week, arguments: 'Today'),
    );
    if (focus == null) {
      final isHoliday = attendance.isHolidayToday;
      return EmptyState(
        topLeft: attendance.weekday,
        topRight: openWeek,
        line1: isHoliday ? "It's a holiday," : 'No classes today,',
        line2: isHoliday ? 'nothing counts.' : 'nothing to skip.',
        clip: DotClip.train,
        tone: DotTone.skip,
        isOpen: isOpen,
        pictureKey: pictureKey,
        button: isHoliday
            ? AppButton.outlined(
                'Undo',
                onPressed: () => attendance.setHolidayToday(isHoliday: false),
              )
            : null,
      );
    }

    final answer = TodayScreen._answer(attendance, focus);
    final tone = TodayScreen.toneOf(attendance);
    final picked = _pickedFor == focus.recordId ? _picked : null;
    final isMarked =
        focus.isSkipped || focus.isCancelled || focus.isOnDuty || focus.isWent;
    return PageFrame(
      topLeft: Text(
        '${attendance.weekday} ${clockTime(focus.slot.startMinute)}',
        style: AppTextStyles.label.copyWith(color: AppColors.greyText),
      ),
      topRight: openWeek,
      headline: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Headline(answer.line1, answer.line2),
          AttendanceLine(
            now: attendance.resultFor(focus.subject),
            afterSkip: attendance.resultAfterSkip(focus),
          ),
        ],
      ),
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
              trailing: todayClassStatus(c, attendance.resultForClass(c)),
              color: c.slot.id == focus.slot.id
                  ? AppColors.white
                  : AppColors.greyHeadline,
              selected: c.slot.id == focus.slot.id,
              onTap: () => attendance.focusOn(c),
            ),
          MarkActions(
            // An answer can be changed here, or let go of, before sliding.
            choices: picked != null && picked.isAnswer
                ? const [MarkChoice.went, MarkChoice.skipped]
                : [
                    if (!focus.isCancelled) MarkChoice.cancelled,
                    if (!focus.isOnDuty) MarkChoice.onDuty,
                    MarkChoice.holiday,
                  ],
            picked: picked,
            onPicked: (choice) => _pick(focus, choice),
          ),
        ],
      ),
      bottom: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: picked == null && isMarked
            ? AppButton.outlined(
                'Undo',
                onPressed: () => attendance.undoMark(focus),
              )
            : picked == null && focus.isAsking
            ? WentButtons(onPicked: (choice) => _pick(focus, choice))
            : SlideBar(
                label:
                    picked?.slideLabel ??
                    (answer.canSkip ? 'Slide to skip' : 'Slide to skip anyway'),
                tone: tone,
                onSlid: () => _slid(attendance, focus, picked),
              ),
      ),
    );
  }
}
