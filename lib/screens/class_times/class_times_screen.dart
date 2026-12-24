import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/week_editor.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/dates.dart';
import '../../utils/day_periods.dart';
import '../../widgets/app_button.dart';
import '../../widgets/ask_bar.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/stepper_row.dart';
import '../../widgets/text_action.dart';
import 'widgets/day_blocks.dart';

/// When classes start and end, for every day of the week.
class ClassTimesScreen extends StatefulWidget {
  const ClassTimesScreen({super.key, this.thenFill = false});

  /// Whether the grid comes next, instead of going back to it.
  final bool thenFill;

  @override
  State<ClassTimesScreen> createState() => _ClassTimesScreenState();
}

class _ClassTimesScreenState extends State<ClassTimesScreen> {
  static const _step = DayTimes.step;

  late final WeekEditor _editor = context.read();
  late DayPlan _plan = DayPlan(_editor.draft.periods);
  int _chosen = 0;

  /// Whether the rows change only the chosen class.
  bool _onlyChosen = false;

  /// Waits for a yes, because it resets classes that were changed one by one.
  DayTimes? _waiting;

  void _changeAll(DayTimes Function(DayTimes times) change) {
    final next = change(_plan.times);
    setState(() {
      if (_plan.hasSingleChanges) {
        _waiting = next;
      } else {
        _use(next);
      }
    });
  }

  void _use(DayTimes times) {
    _plan = DayPlan.from(times);
    _chosen = _chosen.clamp(0, _plan.periods.length - 1);
    _waiting = null;
  }

  void _choose(int index) => setState(() {
    _onlyChosen = !_onlyChosen || index != _chosen;
    _chosen = index;
    _waiting = null;
  });

  void _save() {
    _editor.setPeriods(_plan.periods);
    final navigator = Navigator.of(context);
    widget.thenFill ? navigator.pushNamed(AppRoutes.fillWeek) : navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final period = _plan.periods[_chosen];
    return EditPage(
      line1: 'When do classes run?',
      line2: 'Set it once.',
      rows: _onlyChosen ? _rowsForOne() : _rowsForAll(),
      note: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          DayBlocks(periods: _plan.periods, chosen: _chosen, onChoose: _choose),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Class ${_chosen + 1}, ${clockTime(period.startMinute)} to '
              '${clockTime(period.endMinute)}',
              style: AppTextStyles.row.copyWith(color: AppColors.white),
            ),
          ),
          if (_onlyChosen)
            TextAction(
              'Change all classes',
              underlined: true,
              alignment: Alignment.centerLeft,
              onTap: () => setState(() => _onlyChosen = false),
            )
          else
            Text(
              'Tap a block to change only that class.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.greySoft,
              ),
            ),
        ],
      ),
      ask: switch (_waiting) {
        null => null,
        final times => AskBar(
          question: 'This resets the classes you changed one by one.',
          yes: 'Reset them',
          onYes: () => setState(() => _use(times)),
          no: 'Keep them',
          onNo: () => setState(() => _waiting = null),
        ),
      },
      buttons: [AppButton('Save', onPressed: _save)],
    );
  }

  List<Widget> _rowsForAll() {
    final times = _plan.times;
    StepperRow row(
      String title,
      String value,
      DayTimes Function(DayTimes times, int by) change, {
      int step = _step,
      DayTimes Function(DayTimes times)? move,
    }) => StepperRow(
      boxed: true,
      title: title,
      value: value,
      onLess: () => _changeAll((t) => change(t, -step)),
      onMore: () => _changeAll((t) => change(t, step)),
      onTitle: move == null ? null : () => _changeAll(move),
      titleHint: 'move it',
    );
    return [
      row(
        'First class',
        clockTimeWithHalf(times.first),
        (t, by) => t.moveFirst(by),
      ),
      row('Each class', '${times.length} min', (t, by) => t.changeLength(by)),
      row(
        'Classes a day',
        '${times.count}',
        (t, by) => t.changeCount(by),
        step: 1,
      ),
      row(
        'Break after ${times.breakAfter}',
        '${times.breakMinutes} min',
        (t, by) => t.changeBreak(by),
        move: (t) => t.moveBreak(),
      ),
      row(
        'Lunch after ${times.lunchAfter}',
        '${times.lunchMinutes} min',
        (t, by) => t.changeLunch(by),
        move: (t) => t.moveLunch(),
      ),
    ];
  }

  List<Widget> _rowsForOne() {
    final period = _plan.periods[_chosen];
    void change(DayPlan next) => setState(() => _plan = next);
    return [
      StepperRow(
        boxed: true,
        title: 'Starts',
        value: clockTimeWithHalf(period.startMinute),
        onLess: () => change(_plan.moveStart(_chosen, -_step)),
        onMore: () => change(_plan.moveStart(_chosen, _step)),
      ),
      StepperRow(
        boxed: true,
        title: 'Ends',
        value: clockTimeWithHalf(period.endMinute),
        onLess: () => change(_plan.moveEnd(_chosen, -_step)),
        onMore: () => change(_plan.moveEnd(_chosen, _step)),
      ),
    ];
  }
}
