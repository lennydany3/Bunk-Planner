import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/class_slot.dart';
import '../../providers/attendance_provider.dart';
import '../../utils/dates.dart';
import '../../widgets/app_button.dart';
import '../../widgets/confirm_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/stepper_row.dart';

/// Subject, start and length of one weekly class.
class EditClassScreen extends StatefulWidget {
  const EditClassScreen({super.key, required this.weekday, this.slot});

  final int weekday;

  /// Null for a new one.
  final ClassSlot? slot;

  @override
  State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
  static const _step = 5;
  static const _shortest = 15;
  static const _longest = 6 * 60;
  static const _day = 24 * 60;

  /// The first class of a day, unless told otherwise.
  static const _usualStart = 9 * 60;

  late final AttendanceProvider _attendance = context.read();
  late int _subject;
  late int _start;
  late int _length;
  bool _lengthChanged = false;

  @override
  void initState() {
    super.initState();
    if (widget.slot case final slot?) {
      _subject = _attendance.subjects.indexWhere((s) => s.id == slot.subjectId);
      _start = slot.startMinute;
      _length = slot.endMinute - slot.startMinute;
      _lengthChanged = true;
    } else {
      final classes = _attendance.classesOn(widget.weekday);
      _subject = 0;
      _length = _usualLength;
      // Straight after the last class, if there is room.
      _start = math.min(
        classes.isEmpty ? _usualStart : classes.last.endMinute,
        _day - _length,
      );
    }
  }

  int get _usualLength => _attendance.subjects[_subject].hoursPerClass * 60;

  void _changeSubject(int by) => setState(() {
    final count = _attendance.subjects.length;
    _subject = (_subject + by) % count;
    if (!_lengthChanged) _length = math.min(_usualLength, _day - _start);
  });

  void _changeStart(int by) =>
      setState(() => _start = (_start + by).clamp(0, _day - _length));

  void _changeLength(int by) => setState(() {
    _lengthChanged = true;
    final longest = math.min(_longest, _day - _start);
    _length = (_length + by).clamp(math.min(_shortest, longest), longest);
  });

  void _save() {
    _attendance.saveClass(
      old: widget.slot,
      subject: _attendance.subjects[_subject],
      weekday: widget.weekday,
      startMinute: _start,
      endMinute: _start + _length,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final subject = _attendance.subjects[_subject];
    return EditPage(
      line1: '${subject.name},',
      line2: '${shortNameOfWeekday(widget.weekday)} at ${clockTime(_start)}.',
      rows: [
        StepperRow(
          title: 'Subject',
          value: subject.name,
          onLess: () => _changeSubject(-1),
          onMore: () => _changeSubject(1),
        ),
        StepperRow(
          title: 'Starts',
          value: '${clockTime(_start)} ${_start < _day ~/ 2 ? 'am' : 'pm'}',
          onLess: () => _changeStart(-_step),
          onMore: () => _changeStart(_step),
        ),
        StepperRow(
          title: 'Length',
          value: '$_length min',
          onLess: () => _changeLength(-_step),
          onMore: () => _changeLength(_step),
        ),
      ],
      buttons: [
        AppButton('Save', onPressed: _save),
        if (widget.slot case final slot?)
          ConfirmButton(
            'Remove',
            onConfirmed: () {
              _attendance.removeClass(slot);
              Navigator.of(context).pop();
            },
          ),
      ],
    );
  }
}
