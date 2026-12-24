import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../models/week_class.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/week_editor.dart';
import '../../utils/photo_question.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/ask_bar.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import 'widgets/check_body.dart';

/// What was found in the photo. Nothing is saved before someone looked at
/// every doubt and said that it looks right.
class CheckTimetableScreen extends StatefulWidget {
  const CheckTimetableScreen({super.key});

  @override
  State<CheckTimetableScreen> createState() => _CheckTimetableScreenState();
}

enum _Ask { nothing, leave, replace }

class _CheckTimetableScreenState extends State<CheckTimetableScreen> {
  late final WeekEditor _editor;
  _Ask _ask = _Ask.nothing;

  @override
  void initState() {
    super.initState();
    _editor = context.read(); // Not possible any more in dispose.
  }

  @override
  void dispose() {
    // However this page was closed, a week nobody checked is not kept.
    scheduleMicrotask(_editor.stopPhoto);
    super.dispose();
  }

  void _show(_Ask ask) => setState(() => _ask = ask);

  void _done() => _editor.replacesClasses ? _show(_Ask.replace) : _save();

  void _save() {
    // During setup this page goes away too: its photo is used up.
    final isSetup = !context.read<AttendanceProvider>().introDone;
    final hasNew = _editor.save();
    AppRoutes.afterWeek(
      Navigator.of(context),
      isSetup: false,
      hasNew: hasNew || isSetup,
    );
  }

  void _tap(int weekday, int row) {
    if (_editor.draft.inTheWay(weekday, row) case final other?) {
      _edit(other);
    } else {
      _pick((weekday: weekday, row: row));
    }
  }

  void _pick(GridCell cell) =>
      Navigator.of(context).pushNamed(AppRoutes.pickSubject, arguments: cell);

  void _edit(WeekClass item) =>
      Navigator.of(context).pushNamed(AppRoutes.editClass, arguments: item);

  void _changeTimes() =>
      Navigator.of(context).pushNamed(AppRoutes.classTimes, arguments: false);

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<WeekEditor>();
    final count = editor.draft.classes.length;
    final left = editor.questions.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _show(_Ask.leave);
      },
      child: AppPage(
        child: PageFrame(
          topLeft: TextAction(
            '< Back',
            semanticLabel: 'Back',
            alignment: Alignment.centerLeft,
            onTap: () => _show(_Ask.leave),
          ),
          topRight: TextAction('Times', underlined: true, onTap: _changeTimes),
          headline: Headline(
            'Found $count ${count == 1 ? 'class' : 'classes'},',
            switch (left) {
              0 => 'is it all right?',
              1 => '1 needs a look.',
              _ => '$left need a look.',
            },
          ),
          headlineGap: 28,
          contentScrolls: false,
          content: CheckBody(
            onTap: _tap,
            onEdit: _edit,
            onPick: _pick,
            onChangeTimes: _changeTimes,
          ),
          bottom: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 34),
            child: switch (_ask) {
              _Ask.leave => AskBar(
                question: 'Throw away what I read?',
                yes: 'Throw away',
                onYes: () => Navigator.of(context).pop(),
                no: 'Keep going',
                onNo: () => _show(_Ask.nothing),
              ),
              _Ask.replace when left == 0 => AskBar(
                question:
                    'This replaces your weekly classes. Your attendance stays.',
                yes: 'Replace them',
                onYes: _save,
                no: 'Not yet',
                onNo: () => _show(_Ask.nothing),
              ),
              _ => SizedBox(
                width: double.infinity,
                child: left == 0
                    ? AppButton('Looks right', onPressed: _done)
                    : AppButton.waiting('$left left to check'),
              ),
            },
          ),
        ),
      ),
    );
  }
}
