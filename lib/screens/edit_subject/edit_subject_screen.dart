import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/subject.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/answers.dart';
import '../../utils/attendance_calculator.dart';
import '../../widgets/app_button.dart';
import '../../widgets/confirm_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/stepper_row.dart';
import '../../widgets/text_row.dart';

/// Name and hours of one subject.
class EditSubjectScreen extends StatefulWidget {
  const EditSubjectScreen({super.key, this.subject});

  /// Null for a new one.
  final Subject? subject;

  @override
  State<EditSubjectScreen> createState() => _EditSubjectScreenState();
}

class _EditSubjectScreenState extends State<EditSubjectScreen> {
  static const _longestClass = 6;

  late final AttendanceProvider _attendance = context.read();
  final _name = TextEditingController();
  final _attended = TextEditingController();
  final _held = TextEditingController();
  int _hoursPerClass = 1;

  /// A problem with the name is only shown after trying to save.
  bool _triedToSave = false;

  @override
  void initState() {
    super.initState();
    if (widget.subject case final subject?) {
      final now = _attendance.resultFor(subject);
      _name.text = subject.name;
      _attended.text = '${now.attended}';
      _held.text = '${now.held}';
      _hoursPerClass = subject.hoursPerClass;
    }
    for (final field in [_name, _attended, _held]) {
      field.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    for (final field in [_name, _attended, _held]) {
      field.dispose();
    }
    super.dispose();
  }

  int get _attendedHours => int.tryParse(_attended.text) ?? 0;
  int get _heldHours => int.tryParse(_held.text) ?? 0;

  String? get _nameProblem {
    if (_name.text.trim().isEmpty) return 'Give it a name.';
    if (_attendance.isNameTaken(_name.text, by: widget.subject)) {
      return 'You already have that one.';
    }
    return null;
  }

  String? get _hoursProblem => _attendedHours > _heldHours
      ? "You can't attend more than were held."
      : null;

  /// The answer for these numbers, or what is wrong with them.
  String get _note {
    if (_hoursProblem case final problem?) return problem;
    if (_triedToSave) {
      if (_nameProblem case final problem?) return problem;
    }
    if (_heldHours == 0) return '';
    final result = calculateAttendance(
      attended: _attendedHours,
      held: _heldHours,
      minimum: _attendance.minimum,
      hoursPerClass: _hoursPerClass,
    );
    return '${result.percentLabel}, ${subjectStatus(result)}';
  }

  void _step(int by) => setState(
    () => _hoursPerClass = (_hoursPerClass + by).clamp(1, _longestClass),
  );

  void _save() {
    if (_hoursProblem != null || _nameProblem != null) {
      setState(() => _triedToSave = true);
      return;
    }
    _attendance.saveSubject(
      old: widget.subject,
      name: _name.text,
      attended: _attendedHours,
      held: _heldHours,
      hoursPerClass: _hoursPerClass,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    return EditPage(
      line1: name.isEmpty ? 'New subject,' : '$name,',
      line2: 'where are you now?',
      rows: [
        TextRow(title: 'Name', controller: _name),
        TextRow(
          title: 'Hours attended',
          controller: _attended,
          isNumber: true,
          longest: 3,
        ),
        TextRow(
          title: 'Hours held',
          controller: _held,
          isNumber: true,
          longest: 3,
          isLast: true,
        ),
        StepperRow(
          title: 'Hours per class',
          value: '$_hoursPerClass',
          onLess: () => _step(-1),
          onMore: () => _step(1),
        ),
      ],
      note: Semantics(
        liveRegion: true,
        child: Text(
          _note,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
        ),
      ),
      buttons: [
        AppButton('Save', onPressed: _save),
        if (widget.subject case final subject?)
          ConfirmButton(
            'Remove',
            onConfirmed: () {
              _attendance.removeSubject(subject);
              Navigator.of(context).pop();
            },
          ),
      ],
    );
  }
}
