import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/subject.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/answers.dart';
import '../../utils/attendance_calculator.dart';
import '../../utils/subject_code.dart';
import '../../widgets/app_button.dart';
import '../../widgets/ask_bar.dart';
import '../../widgets/confirm_button.dart';
import '../../widgets/edit_page.dart';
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
  late final AttendanceProvider _attendance = context.read();
  final _name = TextEditingController();
  final _attended = TextEditingController();
  final _held = TextEditingController();
  final _code = TextEditingController();

  /// Asks before the marked classes of this subject are cleared.
  bool _asking = false;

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
      _code.text = subject.code;
    }
    for (final field in [_name, _code, _attended, _held]) {
      field.addListener(_changed);
    }
  }

  void _changed() => setState(() => _asking = false);

  @override
  void dispose() {
    for (final field in [_name, _code, _attended, _held]) {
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
    if (_code.text.trim().isNotEmpty &&
        _attendance.isCodeTaken(_code.text, by: widget.subject)) {
      return 'That short name is taken.';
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
      hoursPerClass: _usualHours,
    );
    return '${result.percentLabel}, ${subjectStatus(result)}';
  }

  int get _usualHours => switch (widget.subject) {
    null => 1,
    final subject => _attendance.usualHours(subject),
  };

  void _save({bool clearHistory = false}) {
    if (_hoursProblem != null || _nameProblem != null) {
      setState(() => _triedToSave = true);
      return;
    }
    final saved = _attendance.saveSubject(
      old: widget.subject,
      name: _name.text,
      code: _code.text,
      attended: _attendedHours,
      held: _heldHours,
      clearHistory: clearHistory,
    );
    saved ? Navigator.of(context).pop() : setState(() => _asking = true);
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    return EditPage(
      line1: name.isEmpty ? 'New subject,' : '$name,',
      line2: 'where are you now?',
      rows: [
        TextRow(title: 'Name', controller: _name, longest: 40),
        TextRow(title: 'Short name', controller: _code, longest: longestCode),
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
      ],
      note: Semantics(
        liveRegion: true,
        child: Text(
          _note,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
        ),
      ),
      ask: _asking
          ? AskBar(
              question:
                  "These hours don't fit the classes already marked. Clear "
                  'those and use your numbers?',
              yes: 'Clear them',
              onYes: () => _save(clearHistory: true),
              no: 'Go back',
              onNo: () => setState(() => _asking = false),
            )
          : null,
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
