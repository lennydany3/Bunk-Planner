import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../models/week_class.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/week_editor.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/ask_bar.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import 'widgets/fill_week_body.dart';

/// Tap a whole week of classes into the grid.
class FillWeekScreen extends StatefulWidget {
  const FillWeekScreen({super.key});

  @override
  State<FillWeekScreen> createState() => _FillWeekScreenState();
}

class _FillWeekScreenState extends State<FillWeekScreen> {
  bool _askingToLeave = false;

  void _back() {
    // While setting up, the draft is kept for when they come back.
    final isSetup = !context.read<AttendanceProvider>().introDone;
    if (isSetup || !context.read<WeekEditor>().hasChanges) {
      Navigator.of(context).pop();
    } else {
      setState(() => _askingToLeave = true);
    }
  }

  void _throwAway() {
    context.read<WeekEditor>().discard();
    Navigator.of(context).pop();
  }

  void _done() {
    final navigator = Navigator.of(context);
    final isSetup = !context.read<AttendanceProvider>().introDone;
    final hasNew = context.read<WeekEditor>().save();
    if (isSetup) {
      navigator.pushNamed(AppRoutes.editSubjects);
    } else if (hasNew) {
      // New subjects still need their hours.
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.editSubjects,
        (route) => route.isFirst,
      );
    } else {
      // Back to the week if it was opened from there.
      navigator.popUntil(
        (route) => route.isFirst || route.settings.name == AppRoutes.week,
      );
    }
  }

  void _tap(int weekday, int row) {
    final editor = context.read<WeekEditor>();
    if (editor.draft.inTheWay(weekday, row) case final other?) {
      _edit(other);
    } else if (editor.chosen == null) {
      Navigator.of(context).pushNamed(AppRoutes.newSubject);
    } else {
      editor.tap(weekday, row);
    }
  }

  void _hold(int weekday, int row) {
    final draft = context.read<WeekEditor>().draft;
    final item = draft.at(weekday, row)?.item ?? draft.inTheWay(weekday, row);
    item == null ? _tap(weekday, row) : _edit(item);
  }

  void _edit(WeekClass item) =>
      Navigator.of(context).pushNamed(AppRoutes.editClass, arguments: item);

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<WeekEditor>();
    final count = editor.draft.classes.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppPage(
        child: PageFrame(
          topLeft: TextAction(
            '< Back',
            semanticLabel: 'Back',
            alignment: Alignment.centerLeft,
            onTap: _back,
          ),
          topRight: Row(
            spacing: 20,
            children: [
              if (editor.canUndo)
                TextAction('Undo', underlined: true, onTap: editor.undo),
              TextAction(
                'Times',
                underlined: true,
                onTap: () =>
                    Navigator.of(context)
                        .pushNamed(AppRoutes.classTimes, arguments: false),
              ),
            ],
          ),
          headline: _HeadlineWithSaturday(
            onSaturday: editor.draft.showSaturday ? null : editor.addSaturday,
          ),
          headlineGap: 28,
          contentScrolls: false,
          content: FillWeekBody(
            onTap: _tap,
            onHold: _hold,
            onJoin: editor.chosen == null
                ? (weekday, from, _) => _tap(weekday, from)
                : editor.join,
            onEdit: _edit,
          ),
          bottom: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 34),
            child: _askingToLeave
                ? AskBar(
                    question: 'Leave without saving your changes?',
                    yes: 'Throw away',
                    onYes: _throwAway,
                    no: 'Keep going',
                    onNo: () => setState(() => _askingToLeave = false),
                  )
                : SizedBox(
                    width: double.infinity,
                    child: AppButton(
                      'Done, $count ${count == 1 ? 'class' : 'classes'}',
                      onPressed: _done,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _HeadlineWithSaturday extends StatelessWidget {
  const _HeadlineWithSaturday({required this.onSaturday});

  /// Null once Saturday shows.
  final VoidCallback? onSaturday;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(child: Headline('Pick a subject,', 'tap its classes.')),
        if (onSaturday case final onSaturday?)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextAction(
              '+ Sat',
              semanticLabel: 'Add Saturday',
              alignment: Alignment.bottomRight,
              onTap: onSaturday,
            ),
          ),
      ],
    );
  }
}
