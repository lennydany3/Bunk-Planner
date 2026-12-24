import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/week_class.dart';
import '../../providers/week_editor.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/dates.dart';
import '../../utils/day_periods.dart';
import '../../widgets/app_button.dart';
import '../../widgets/confirm_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/stepper_row.dart';

/// One weekly class, also at a time that is not in the grid.
class EditClassScreen extends StatefulWidget {
  const EditClassScreen({super.key, required this.item});

  final WeekClass item;

  @override
  State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
  static const _step = 5;
  static const _shortest = 15;
  static const _day = 24 * 60;

  late final WeekEditor _editor = context.read();
  late WeekClass _item = widget.item;

  void _changeSubject(int by) {
    final all = _editor.subjects;
    final now = all.indexWhere((s) => s.id == _item.subjectId);
    final next = all[(now + by) % all.length];
    setState(() => _item = _item.copyWith(subjectId: next.id));
  }

  void _moveStart(int by) {
    final start = _item.startMinute + by, end = _item.endMinute + by;
    if (start < 0 || end > _day) return;
    setState(() => _item = _item.copyWith(startMinute: start, endMinute: end));
  }

  void _moveEnd(int by) {
    final end = _item.endMinute + by;
    if (end - _item.startMinute < _shortest || end > _day) return;
    setState(() => _item = _item.copyWith(endMinute: end));
  }

  void _changeLength(int by) {
    final next = _editor.draft.withHours(_item, _item.hours + by);
    if (next != null) setState(() => _item = next);
  }

  void _finish(WeekClass? next) {
    _editor.replace(widget.item, next);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final subject = _editor.subject(_item.subjectId);
    final clash = _editor.draft.clashOf(_item, old: widget.item);
    return EditPage(
      line1: '${subject.shortName},',
      line2:
          '${shortNameOfWeekday(_item.weekday)} at '
          '${clockTime(_item.startMinute)}.',
      rows: [
        StepperRow(
          title: 'Subject',
          value: subject.code,
          onLess: () => _changeSubject(-1),
          onMore: () => _changeSubject(1),
        ),
        StepperRow(
          title: 'Starts',
          value: clockTimeWithHalf(_item.startMinute),
          onLess: () => _moveStart(-_step),
          onMore: () => _moveStart(_step),
        ),
        StepperRow(
          title: 'Ends',
          value: clockTimeWithHalf(_item.endMinute),
          onLess: () => _moveEnd(-_step),
          onMore: () => _moveEnd(_step),
        ),
        StepperRow(
          title: 'Length',
          value: _item.hours == 1 ? '1 period' : '${_item.hours} periods',
          onLess: () => _changeLength(-1),
          onMore: () => _changeLength(1),
        ),
      ],
      note: Semantics(
        liveRegion: true,
        child: Text(
          clash == null
              ? ''
              : '${_editor.subject(clash.subjectId).code} is there until '
                    '${clockTime(clash.endMinute)}.',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
        ),
      ),
      buttons: [
        AppButton(
          'Save',
          onPressed: () {
            if (clash == null) _finish(_item);
          },
        ),
        ConfirmButton('Remove', onConfirmed: () => _finish(null)),
      ],
    );
  }
}
