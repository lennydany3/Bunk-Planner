import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../providers/week_editor.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/subject_code.dart';
import '../../widgets/app_button.dart';
import '../../widgets/edit_page.dart';
import '../../widgets/text_row.dart';

/// The name of a new subject and the short name for the grid.
class NewSubjectScreen extends StatefulWidget {
  const NewSubjectScreen({super.key});

  @override
  State<NewSubjectScreen> createState() => _NewSubjectScreenState();
}

class _NewSubjectScreenState extends State<NewSubjectScreen> {
  late final WeekEditor _editor = context.read();
  final _name = TextEditingController();
  final _code = TextEditingController();

  /// The short name follows the name until it is changed by hand.
  String _madeCode = '';
  String _problem = '';

  @override
  void initState() {
    super.initState();
    _name.addListener(() {
      final code = _editor.codeFor(_name.text);
      if (_code.text == _madeCode) _code.text = code;
      _madeCode = code;
      _clearProblem();
    });
    _code.addListener(_clearProblem);
  }

  void _clearProblem() {
    if (_problem.isNotEmpty) setState(() => _problem = '');
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _add() {
    final name = _name.text.trim();
    final code = _code.text.trim().isEmpty ? _madeCode : _code.text.trim();
    final problem = name.isEmpty
        ? 'Give it a name.'
        : _editor.isNameTaken(name)
        ? 'You already have that one.'
        : _editor.isCodeTaken(code)
        ? 'That short name is taken.'
        : '';
    if (problem.isNotEmpty) {
      setState(() => _problem = problem);
      return;
    }
    _editor.addSubject(name: name, code: code);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return EditPage(
      line1: 'New subject,',
      line2: "what's it called?",
      rows: [
        TextRow(title: 'Name', controller: _name, longest: 40),
        TextRow(
          title: 'Short name',
          controller: _code,
          longest: longestCode,
          isLast: true,
        ),
      ],
      note: Semantics(
        liveRegion: true,
        child: Text(
          _problem,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
        ),
      ),
      buttons: [AppButton('Add', onPressed: _add)],
    );
  }
}
